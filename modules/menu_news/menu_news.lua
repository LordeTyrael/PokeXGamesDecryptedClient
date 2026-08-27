-- chunkname: @/assets/modules/menu_news/menu_news.klua

CHANGELOG_REQUEST_INTERVAL = 600
UPDATE_CONTENT_TIME_DIFFERENCE = 1209600

local p_lastChangelogRequest, p_lastBannerRequest, p_lastUpdateContentRequest

function init()
	e_styler = g_styler:fork("menu_news")

	e_styler:import("update_content")

	e_menu = e_styler:createWidget("MenuNews", g_rootWidget)
	e_newsList = e_menu:recursiveChild("newsList")
	e_newsListScrollablePanel = e_menu:recursiveChild("newsListScrollablePanel")
	e_changeLogPanel = e_menu:recursiveChild("changeLogPanel")
	e_changeLogScrollPanel = e_menu:recursiveChild("changeLogScrollPanel")
	e_changeDate = e_menu:recursiveChild("changeDate")
	e_carouselPanel = e_menu:recursiveChild("carouselPanel")
	e_carouselImageA = e_menu:recursiveChild("carouselImageA")
	e_carouselImageB = e_menu:recursiveChild("carouselImageB")
	e_carouselImage = e_carouselImageA
	e_carouselTitle = e_menu:recursiveChild("carouselTitle")
	e_carouselChooser = e_menu:recursiveChild("carouselChooser")
	e_posts = {}
	e_imagePosts = {}
	e_updateContentPanel = e_styler:createWidget("UpdateContentPanel", g_rootWidget)
	e_updateContentPosts = {}
	e_guarder = guarder.new(e_menu, e_updateContentPanel)
	e_seenUpdateContent = g_settings.get("seen-update-content")

	g_states:refreshState("menu_news")
end

function terminate()
	cancelRequests()
	g_settings.set("seen-update-content", e_seenUpdateContent)
	e_guarder:destroy()
end

function enter()
	modules.menu_navbar.show()
	e_menu:setCustomState("reduced", false)
	loadChangeLogAndBanners()

	if not e_menu:isOn() then
		e_menu:on()
		e_guarder:rescheduleEvent("animate-list", animatePostsList, 100)
	end

	return 500
end

function leave()
	e_guarder:scheduleEvent(function()
		g_sounds.asyncPlaySoundEffectEx("ui/transition_01", g_sounds.getInterfaceVolume())
	end, 250)

	if e_guarder:isAcquired("check-unseen-news") then
		e_guarder:release("check-unseen-news")
		modules.menu_background.checkUnseenNews(true)
	end

	if g_states:isState("menu_login") then
		if modules.menu_background.isNewsHidden() then
			e_menu:setCustomState("reduced", true)
		end

		setMenuOn(false)

		return 200
	end

	e_menu:off()
	e_carouselPanel:uncheck()
	e_changeLogScrollPanel:uncheck()
	modules.menu_background.hideMessage()
	cancelRequests()
	e_guarder:release("carousel")

	return 500
end

function show()
	e_menu:setCustomState("reduced", true)
	loadChangeLogAndBanners()

	if modules.menu_background.isNewsHidden() then
		modules.menu_background.hideMessage()
	elseif not e_menu:isOn() then
		e_menu:on()
	end
end

function hide()
	if e_guarder:isAcquired("check-unseen-news") then
		e_guarder:release("check-unseen-news")
		modules.menu_background.checkUnseenNews(true)
	end

	e_guarder:release("carousel")
	e_menu:off()
	e_carouselPanel:uncheck()
	e_changeLogScrollPanel:uncheck()
	modules.menu_background.hideMessage()
end

function showPanel()
	e_menuPanel:on()
end

function hidePanel()
	e_menuPanel:off()
end

function showNews()
	e_menuPanel:unchange()
end

function showChangelog()
	e_menuPanel:change()
end

function cancelRequests()
	cancelChangeLogRequests()
	cancelBannerRequests()
	cancelUpdateContentRequests()
end

function cancelChangeLogRequests()
	if e_requestId then
		g_http:cancel(e_requestId)
	end
end

function cancelBannerRequests()
	if e_bannerRequestId then
		g_http:cancel(e_bannerRequestId)
	end
end

function cancelUpdateContentRequests()
	if e_updateContentRequestId then
		g_http:cancel(e_updateContentRequestId)

		if modules.menu_characters then
			modules.menu_characters.removeLoginBlock("news-update-content")
		end
	end
end

function loadChangeLogAndBanners(async)
	loadChangeLog(async)
	loadBanners(async)
end

function loadChangeLog(async)
	cancelRequests()

	if async or e_loadAsync then
		if p_lastChangelogRequest and p_lastChangelogRequest + CHANGELOG_REQUEST_INTERVAL > g_clock.seconds() then
			return
		end

		e_requestId = g_http:get("/api/posts/latest/" .. g_app.getLanguage() .. "/changelog", function(status)
			if status == HttpStatus.Ok then
				local body = g_http:getBodyFromReceivedRequest(e_requestId)

				setChangeLogPosts(cjson.decode(body))

				e_loadAsync = true
			end
		end)
	else
		modules.menu_background.displayLoadMessage(tr("Loading news"))

		e_requestId = g_http:get("/api/posts/latest/" .. g_app.getLanguage() .. "/changelog", function(status, body)
			modules.menu_background.hideMessage()

			if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
				return
			end

			if status == HttpStatus.Ok then
				body = g_http:getBodyFromReceivedRequest(e_requestId)

				setChangeLogPosts(cjson.decode(body))

				e_loadAsync = true
			elseif not g_states:isState("menu_login") and not g_states:isState("menu_news") then
				return
			elseif status == HttpStatus.BadRequest then
				modules.menu_background.displayStaticMessage(body)
			elseif status == HttpStatus.BadGateway then
				-- block empty
			else
				modules.menu_background.displayStaticMessage(tr("%s (Error %d)", body, status))
			end
		end)
	end
end

function loadBanners(async)
	cancelBannerRequests()
	e_guarder:addEvent(function()
		if not e_guarder:isAcquired("carousel") and e_menu:isOn() and e_carouselChooser:getChildCount() > 0 then
			emit(e_carouselChooser, "onChildFocusChange")
		end
	end)

	if async or e_loadAsyncBanners then
		if p_lastBannerRequest and p_lastBannerRequest + CHANGELOG_REQUEST_INTERVAL > g_clock.seconds() then
			return
		end

		e_bannerRequestId = g_http:get("/api/posts/latest/" .. g_app.getLanguage() .. "/banner", function(status)
			if status == HttpStatus.Ok then
				local body = g_http:getBodyFromReceivedRequest(e_bannerRequestId)

				setBanners(cjson.decode(body))

				e_loadAsyncBanners = true
			end
		end)
	else
		e_bannerRequestId = g_http:get("/api/posts/latest/" .. g_app.getLanguage() .. "/banner", function(status, body)
			modules.menu_background.hideMessage()

			if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
				return
			end

			if status == HttpStatus.Ok then
				body = g_http:getBodyFromReceivedRequest(e_bannerRequestId)

				setBanners(cjson.decode(body))

				e_loadAsyncBanners = true
			elseif not g_states:isState("menu_login") and not g_states:isState("menu_news") then
				return
			elseif status == HttpStatus.BadRequest then
				modules.menu_background.displayStaticMessage(body)
			elseif status == HttpStatus.BadGateway then
				-- block empty
			else
				modules.menu_background.displayStaticMessage(tr("%s (Error %d)", body, status))
			end
		end)
	end
end

function loadUpdateContent(async)
	cancelUpdateContentRequests()

	local now = os.time()
	local route = string.format("/api/posts/updatecontent/%s/%s/%s", g_app.getLanguage(), MAX_LEVEL, now - UPDATE_CONTENT_TIME_DIFFERENCE)

	if async or e_loadAsyncUpdateContent then
		if p_lastUpdateContentRequest and p_lastUpdateContentRequest + CHANGELOG_REQUEST_INTERVAL > g_clock.seconds() then
			return
		end

		e_updateContentRequestId = g_http:get(route, function(status)
			if status == HttpStatus.Ok then
				local body = g_http:getBodyFromReceivedRequest(e_updateContentRequestId)

				setUpdateContent(cjson.decode(body))

				e_loadAsyncUpdateContent = true
			end
		end)
	else
		modules.menu_characters.addLoginBlock("news-update-content")

		e_updateContentRequestId = g_http:get(route, function(status, body)
			modules.menu_background.hideMessage()

			if status == HttpStatus.ClientDisconnect or status == HttpStatus.OperationAborted then
				modules.menu_characters.removeLoginBlock("news-update-content")

				return
			end

			if status == HttpStatus.Ok then
				body = g_http:getBodyFromReceivedRequest(e_updateContentRequestId)

				local ret = setUpdateContent(cjson.decode(body))

				if not ret then
					modules.menu_characters.removeLoginBlock("news-update-content")
				end

				e_loadAsyncUpdateContent = true
			elseif not g_states:isState("menu_login") and not g_states:isState("menu_news") then
				modules.menu_characters.removeLoginBlock("news-update-content")

				return
			elseif status == HttpStatus.BadRequest then
				modules.menu_background.displayStaticMessage(body)
				modules.menu_characters.removeLoginBlock("news-update-content")
			elseif status == HttpStatus.BadGateway then
				modules.menu_characters.removeLoginBlock("news-update-content")
			else
				modules.menu_background.displayStaticMessage(tr("%s (Error %d)", body, status))
				modules.menu_characters.removeLoginBlock("news-update-content")
			end
		end)
	end
end

function prevPost()
	if not e_currentPost then
		return
	end
end

function nextPost()
	if not e_currentPost then
		return
	end
end

function setPost(id)
	e_currentPost = id

	local post = e_posts[id]

	if post then
		e_changeDate:setText(post.date)
		e_changeLogScrollPanel:child("changeLog"):clearText()
		e_changeLogScrollPanel:child("changeLog"):setHeight(1)
		e_changeLogScrollPanel:child("changeLog"):setMarkdown(post.text)
		e_changeLogScrollPanel:check()
	else
		e_changeLogScrollPanel:uncheck()
	end
end

function setCarouselPost(id)
	local post = e_imagePosts[id]

	if not post then
		e_carouselPanel:uncheck()
	else
		if post.loading then
			e_carouselImage:on()
		else
			e_carouselImage:off()
		end

		local hidden = post.image == "placeholder"

		if not hidden then
			e_carouselImage:unchange()
			e_carouselImage:setImageSource(post.image)

			e_carouselImage.postLink = post.text
		else
			e_carouselImage:change()
		end

		e_carouselImage:check()
		e_carouselTitle:setText(post.title)
		e_carouselPanel:check()

		if e_carouselImage == e_carouselImageA then
			e_carouselImage = e_carouselImageB
		else
			e_carouselImage = e_carouselImageA
		end

		e_carouselImage:lower()

		if not e_loadAsync or hidden then
			e_carouselImage:uncheck()
		end

		if e_menu:isOn() then
			e_guarder:rescheduleEvent("carousel", function()
				local nextPostId = id % #e_imagePosts + 1

				e_carouselChooser:focusChild(e_carouselChooser:getChildByIndex(nextPostId))
			end, 5000)
		end
	end
end

function addCarouselPost(post)
	if #e_imagePosts >= 5 then
		return
	end

	table.insert(e_imagePosts, post)

	local carouselButton = e_styler:createWidget("CarouselButton", e_carouselChooser)

	if #e_imagePosts == 1 then
		carouselButton:focus()
	end
end

function updateCarouselPost(post)
	if e_carouselTitle:getText() == post.title then
		setCarouselPost(e_carouselChooser:getChildIndex(e_carouselChooser:getFocusedChild()))
	end
end

function updateCarouselPostContent(carousel, content)
	carousel:child("title"):setText(content.title)
	carousel:child("text"):setText(content.text)

	local carouselImage = carousel:child("image")

	if content.loading then
		carouselImage:off()
	else
		carouselImage:on()
	end

	local hidden = content.image == "placeholder"

	if not hidden then
		carouselImage:unchange()
		carouselImage:setImageSource(content.image)
	else
		carouselImage:change()
	end
end

function setChangeLogPosts(posts)
	if table.empty(posts) or not posts[1] or not posts[1].id then
		return
	end

	p_lastChangelogRequest = g_clock.seconds()

	local lastSeenNews = g_settings.get("last-seen-news")

	e_lastNewsId = posts[1].id

	if lastSeenNews and lastSeenNews ~= e_lastNewsId then
		modules.menu_background.checkUnseenNews()
	elseif not lastSeenNews then
		setLastSeenNews()
	end

	e_posts = posts

	hidePost()
	updatePostsList()
end

function setBanners(banners)
	if table.empty(banners) or not banners[1] or not banners[1].id then
		return
	end

	p_lastBannerRequest = g_clock.seconds()
	e_imagePosts = {}

	e_carouselChooser:destroyChildren()

	for i, post in pairs(banners) do
		local image = string.match(post.text, "%!%[[^]]*%]%(([^)]+)%)")

		post.text = string.trim(string.gsub(post.text, "%!%[[^]]*%]%(([^)]+)%)", ""))
		post.image = image

		downloadImage(image, function()
			post.image = "/assets/images_ui/loading"
			post.loading = true
		end, function(filename, error)
			if error then
				lWarning("Could not download news image, returned body \"%s\"", error)

				post.image = "placeholder"
			else
				post.image = filename
			end

			post.loading = nil

			updateCarouselPost(post)
		end)
		addCarouselPost(post)
	end
end

function setUpdateContent(content)
	if table.empty(content) or not content[1] or not content[1].id then
		return false
	end

	p_lastUpdateContentRequest = g_clock.seconds()

	local filteredContent = {}

	for i, post in pairs(content) do
		local pos = string.find(post.text, "[=]")

		if pos then
			post.image = string.sub(post.text, 1, pos - 2)
			post.link = string.sub(post.text, pos + 2)

			table.insert(filteredContent, post)
		end
	end

	local chosenPost

	for i, post in pairs(filteredContent) do
		if not e_seenUpdateContent or not e_seenUpdateContent[post.id] then
			chosenPost = post

			break
		end
	end

	e_updateContentPosts = filteredContent

	if chosenPost then
		downloadImage(chosenPost.image, function()
			chosenPost.image = "/assets/images_ui/loading"
			chosenPost.loading = true
		end, function(filename, error)
			if error then
				lWarning("Could not download news image, returned body \"%s\"", error)

				chosenPost.image = "placeholder"
			else
				chosenPost.image = filename
			end

			chosenPost.loading = nil

			showUpdateContent(chosenPost)
		end)
	end

	return chosenPost
end

function setMenuOn(visible)
	e_menu:setOn(visible)

	if visible then
		loadChangeLogAndBanners()
	else
		e_carouselPanel:uncheck()
		e_changeLogScrollPanel:uncheck()
		e_guarder:release("carousel")
	end
end

function setLastSeenNews()
	if e_lastNewsId then
		g_settings.set("last-seen-news", e_lastNewsId)
		e_guarder:release("check-unseen-news")
	end
end

function updatePostsList()
	e_newsListScrollablePanel:destroyChildren()

	local highlightFound = false

	for i, post in ipairs(e_posts) do
		post.isExternalLink = post.text:starts("http")
		post.dateText = os.date("%d/%m", post.timestamp)

		local highlight = not highlightFound and not post.isExternalLink
		local postButton = e_styler:createWidget("PostListButton", e_newsListScrollablePanel)

		postButton.postData = post

		postButton:setChanged(highlight)

		local dateWidget = postButton:rchild("date")

		dateWidget:setText(post.dateText)

		local titleWidget = postButton:rchild("title")

		titleWidget:setText(post.title)

		local externalWidget = postButton:rchild("external")

		externalWidget:setVisible(post.isExternalLink)

		if highlight then
			postButton:lower()

			highlightFound = true
		end
	end

	animatePostsList()
end

function animatePostsList()
	for index, child in ipairs(e_newsListScrollablePanel:getChildren()) do
		local duration = (index - 1) * 50 + 200

		duration = tostring(duration) .. "ms"

		child:setMarginTop("-10sp")
		child:applyTransition("margin-top", 0, duration)
		child:setOpacity(1e-12)
		child:applyTransition("opacity", 1, duration)
	end
end

function viewPost(postWidget)
	local post = postWidget.postData

	if not post then
		return
	end

	if post.isExternalLink then
		g_platform.openUrl(post.text)

		return
	end

	e_newsList:hide()
	e_changeLogPanel:show()
	e_changeDate:setText(post.dateText)
	e_changeLogScrollPanel:child("title"):setText(post.title)
	e_changeLogScrollPanel:child("changeLog"):clearText()
	e_changeLogScrollPanel:child("changeLog"):setHeight(1)
	e_changeLogScrollPanel:show()
	e_changeLogScrollPanel:child("changeLog"):setMarkdown(post.text)
	e_changeLogScrollPanel:check()
end

function hidePost()
	e_changeLogPanel:hide()
	e_newsList:show()
end

function showUpdateContent(post)
	if g_game.isOnline() then
		return
	end

	e_updateContentPanel:raiseActivate()
	e_updateContentPanel:setOpacity(1e-12)
	e_updateContentPanel:applyTransition("opacity", 1, "1s cubic ease-out")

	local imageWidget = e_updateContentPanel:rchild("image")

	imageWidget:setImageSource(post.image)

	imageWidget.postLink = post.link
	e_updateContentPanel.postData = post
end

function hideUpdateContent()
	e_updateContentPanel:cancelTransitions()
	e_updateContentPanel:hide()
	modules.menu_characters.removeLoginBlock("news-update-content")
end

function onClickDontShowAgain(self)
	if not e_seenUpdateContent then
		e_seenUpdateContent = {}
	end

	local post = e_updateContentPanel.postData

	if post then
		e_seenUpdateContent[post.id] = true
	end

	hideUpdateContent()
	self:uncheck()
end

function getMenu()
	return e_menu
end
