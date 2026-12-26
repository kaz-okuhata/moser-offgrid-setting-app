package com.moseroffgrid.moser_offgrid_mobile

import android.app.Activity
import android.os.Handler
import android.os.Looper
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.ConsumeParams
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import io.flutter.plugin.common.MethodChannel

class TipJarBilling(
    private val activity: Activity,
) : PurchasesUpdatedListener {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val billingClient = BillingClient.newBuilder(activity)
        .setListener(this)
        .enablePendingPurchases(
            PendingPurchasesParams.newBuilder().enableOneTimeProducts().build(),
        )
        .enableAutoServiceReconnection()
        .build()
    private val readyWaiters = mutableListOf<(Boolean) -> Unit>()
    private var connecting = false
    private var pendingPurchase: MethodChannel.Result? = null
    private var pendingProductId: String? = null
    private var retriedAlreadyOwned = false

    fun start() {
        ensureReady { ready ->
            if (ready) consumeOwnedTips()
        }
    }

    fun fetchProducts(ids: List<String>, result: MethodChannel.Result) {
        ensureReady { ready ->
            if (!ready || ids.isEmpty()) {
                reply(result, emptyList<Map<String, Any>>())
                return@ensureReady
            }
            val products = ids.map { id ->
                QueryProductDetailsParams.Product.newBuilder()
                    .setProductId(id)
                    .setProductType(BillingClient.ProductType.INAPP)
                    .build()
            }
            val params = QueryProductDetailsParams.newBuilder()
                .setProductList(products)
                .build()
            billingClient.queryProductDetailsAsync(params) { billingResult, queryResult ->
                val payload = mutableListOf<Map<String, Any>>()
                if (billingResult.responseCode == BillingClient.BillingResponseCode.OK) {
                    for (details in queryResult.productDetailsList) {
                        val offer = offerFor(details) ?: continue
                        val price = offer.formattedPrice
                        if (price.isNullOrEmpty()) continue
                        payload.add(
                            mapOf(
                                "id" to details.productId,
                                "displayName" to details.name,
                                "displayPrice" to price,
                            ),
                        )
                    }
                }
                reply(result, payload)
            }
        }
    }

    fun purchase(productId: String, result: MethodChannel.Result) {
        if (pendingPurchase != null) {
            reply(result, "error")
            return
        }
        pendingPurchase = result
        pendingProductId = productId
        retriedAlreadyOwned = false
        ensureReady { ready ->
            if (!ready) {
                completePurchase("error")
                return@ensureReady
            }
            queryAndLaunch(productId)
        }
    }

    fun destroy() {
        completePurchase("error")
        readyWaiters.clear()
        connecting = false
        if (billingClient.isReady) {
            billingClient.endConnection()
        }
    }

    override fun onPurchasesUpdated(billingResult: BillingResult, purchases: MutableList<Purchase>?) {
        when (billingResult.responseCode) {
            BillingClient.BillingResponseCode.OK -> {
                val purchase = purchases?.firstOrNull { pendingProductId == null || it.products.contains(pendingProductId) }
                    ?: purchases?.firstOrNull()
                when (purchase?.purchaseState) {
                    Purchase.PurchaseState.PURCHASED -> consumeThenComplete(purchase, "purchased")
                    Purchase.PurchaseState.PENDING -> completePurchase("pending")
                    else -> completePurchase("error")
                }
            }
            BillingClient.BillingResponseCode.USER_CANCELED -> completePurchase("cancelled")
            BillingClient.BillingResponseCode.ITEM_UNAVAILABLE -> completePurchase("not_found")
            BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> {
                if (retriedAlreadyOwned) {
                    completePurchase("error")
                    return
                }
                retriedAlreadyOwned = true
                consumeOwnedTips {
                    val productId = pendingProductId
                    if (productId == null) {
                        completePurchase("error")
                    } else {
                        queryAndLaunch(productId)
                    }
                }
            }
            else -> completePurchase("error")
        }
    }

    private fun queryAndLaunch(productId: String) {
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(
                listOf(
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(productId)
                        .setProductType(BillingClient.ProductType.INAPP)
                        .build(),
                ),
            )
            .build()
        billingClient.queryProductDetailsAsync(params) { billingResult, queryResult ->
            val details = queryResult.productDetailsList.firstOrNull()
            val offer = details?.let { offerFor(it) }
            if (billingResult.responseCode != BillingClient.BillingResponseCode.OK || details == null || offer == null) {
                completePurchase("not_found")
                return@queryProductDetailsAsync
            }
            mainHandler.post {
                val flowBuilder = BillingFlowParams.ProductDetailsParams.newBuilder()
                    .setProductDetails(details)
                val offerToken = offer.offerToken
                if (!offerToken.isNullOrEmpty()) {
                    flowBuilder.setOfferToken(offerToken)
                }
                val flowParams = flowBuilder.build()
                val launchResult = billingClient.launchBillingFlow(
                    activity,
                    BillingFlowParams.newBuilder()
                        .setProductDetailsParamsList(listOf(flowParams))
                        .build(),
                )
                if (launchResult.responseCode != BillingClient.BillingResponseCode.OK) {
                    completePurchase(
                        if (launchResult.responseCode == BillingClient.BillingResponseCode.ITEM_UNAVAILABLE) {
                            "not_found"
                        } else {
                            "error"
                        },
                    )
                }
            }
        }
    }

    private fun consumeThenComplete(purchase: Purchase, outcome: String) {
        consume(purchase) { completePurchase(outcome) }
    }

    private fun consumeOwnedTips(after: (() -> Unit)? = null) {
        val params = QueryPurchasesParams.newBuilder()
            .setProductType(BillingClient.ProductType.INAPP)
            .build()
        billingClient.queryPurchasesAsync(params) { billingResult, purchases ->
            if (billingResult.responseCode != BillingClient.BillingResponseCode.OK) {
                after?.invoke()
                return@queryPurchasesAsync
            }
            val owned = purchases.filter { it.purchaseState == Purchase.PurchaseState.PURCHASED }
            if (owned.isEmpty()) {
                after?.invoke()
                return@queryPurchasesAsync
            }
            var remaining = owned.size
            for (purchase in owned) {
                consume(purchase) {
                    remaining -= 1
                    if (remaining == 0) after?.invoke()
                }
            }
        }
    }

    private fun consume(purchase: Purchase, after: () -> Unit) {
        val params = ConsumeParams.newBuilder()
            .setPurchaseToken(purchase.purchaseToken)
            .build()
        billingClient.consumeAsync(params) { _, _ ->
            mainHandler.post { after() }
        }
    }

    private fun offerFor(details: ProductDetails): ProductDetails.OneTimePurchaseOfferDetails? {
        details.oneTimePurchaseOfferDetails?.let { return it }
        return details.oneTimePurchaseOfferDetailsList?.firstOrNull()
    }

    private fun ensureReady(callback: (Boolean) -> Unit) {
        if (billingClient.isReady) {
            callback(true)
            return
        }
        readyWaiters.add(callback)
        if (connecting) return
        connecting = true
        billingClient.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(billingResult: BillingResult) {
                connecting = false
                val ready = billingResult.responseCode == BillingClient.BillingResponseCode.OK
                val waiters = readyWaiters.toList()
                readyWaiters.clear()
                waiters.forEach { it(ready) }
            }

            override fun onBillingServiceDisconnected() {
                connecting = false
            }
        })
    }

    private fun completePurchase(outcome: String) {
        val result = pendingPurchase ?: return
        pendingPurchase = null
        pendingProductId = null
        reply(result, outcome)
    }

    private fun reply(result: MethodChannel.Result, value: Any?) {
        mainHandler.post { result.success(value) }
    }
}
