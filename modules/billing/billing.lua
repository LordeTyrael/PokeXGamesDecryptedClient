-- chunkname: @/assets/modules/billing/billing.klua

local p_products, p_settings, _onBillingPurchaseItemResult, _onBillingReady, _getProductsIds, _getConsumableProducts, _load

function init()
	connect(g_billing, "onBillingPurchaseItemResult", _onBillingPurchaseItemResult)
	assert(Const)
	_load(Const.Billing)
end

function terminate()
	g_billing.save()
	disconnect(g_billing, "onBillingPurchaseItemResult", _onBillingPurchaseItemResult)
end

function g_billing.save()
	g_settings.setNode("Billing", OTMLNode.fromTable(p_settings))
	g_settings.save()
end

function g_billing.restore()
	local consumable = _getConsumableProducts()
	local consumableIds = _getProductsIds(consumable)

	g_billing.restorePurchases(consumableIds)
end

function g_billing.purchaseProduct(id)
	local product = g_billing.getProduct(id)

	return g_billing.purchaseItem(product:getStoreId(), product:isConsumable())
end

function g_billing.isProductBought(id)
	return (p_settings[id] or 0) >= 1
end

function g_billing.getProduct(id)
	for i = 1, #p_products do
		if p_products[i]:getId() == id then
			return p_products[i]
		end
	end
end

function g_billing.getProductByStoreId(storeId)
	if storeId == "" then
		return nil
	end

	for i = 1, #p_products do
		if p_products[i]:getStoreId() == storeId then
			return p_products[i]
		end
	end
end

function _onBillingPurchaseItemResult(id, success)
	local product = g_billing.getProductByStoreId(id)

	if product then
		local purchaseCount = p_settings[product:getId()] or 0

		if not product:isConsumable() and success and purchaseCount >= 1 then
			return
		end

		if success then
			purchaseCount = purchaseCount + 1
			p_settings[product:getId()] = purchaseCount

			g_billing.save()
		end

		emit(g_billing, "onPurchaseProductResult", product, success)
	else
		lError("Billing itemId " .. id .. "not found")
	end
end

function _getProductsIds(products)
	products = products or p_products

	local ids = {}

	for i = 1, #products do
		table.insert(ids, products[i]:getStoreId())
	end

	return ids
end

function _getConsumableProducts(products)
	products = products or p_products

	local consumables = {}

	for i = 1, #products do
		local product = products[i]

		if product:isConsumable() then
			table.insert(consumables, product)
		end
	end

	return consumables
end

function _load(const)
	p_settings = OTMLNode.toTable(g_settings.getTable("Billing")) or {}
	p_products = {}

	for _, productConfig in pairs(const.products) do
		local product = Product.create()

		product:load(productConfig)
		table.insert(p_products, product)
	end
end
