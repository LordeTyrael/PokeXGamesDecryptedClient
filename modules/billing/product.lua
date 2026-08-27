-- chunkname: @/assets/modules/billing/product.klua

Product = newclass("Product")

function Product.create()
	local product = Product.internalCreate()

	product.m_id = ""
	product.m_storeId = ""
	product.m_isConsumable = false
	product.m_price = 0
	product.m_reward = nil

	return product
end

function Product:load(config)
	self.m_id = config.id

	local os = g_app.getOsName()

	if os == "Android" then
		self.m_storeId = config.googlePlayId
	elseif os == "iOS" then
		self.m_storeId = config.appStoreId
	else
		self.m_storeId = "invalid_" .. config.id
	end

	self.m_isConsumable = config.consumable
	self.m_price = config.price
	self.m_reward = config.reward
end

function Product:getId()
	return self.m_id
end

function Product:getStoreId()
	return self.m_storeId
end

function Product:isConsumable()
	return self.m_isConsumable
end

function Product:getPrice()
	return self.m_price
end

function Product:getPriceCents()
	return self.m_price * 100
end

function Product:getReward()
	return self.m_reward
end
