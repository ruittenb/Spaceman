
SHELL    = /bin/bash

PROJECT  = Spaceman
APPNAME  = $(PROJECT).app
BUILDDIR = build
ARCHIVE  = $(BUILDDIR)/$(PROJECT).xcarchive
IMAGEDIR = $(BUILDDIR)/diskimage
APPFILE  = $(IMAGEDIR)/$(APPNAME)
PBXPROJ  = $(PROJECT).xcodeproj/project.pbxproj
VERSION  = $(shell awk -F'["; ]*' '/MARKETING_VERSION/ { print $$3; exit }' $(PBXPROJ))
IMAGE    = $(BUILDDIR)/$(PROJECT)-$(VERSION).dmg
RCDIR    = ~/.spaceman
AUTHOR   = ruittenb
DOMAIN   = dev.$(AUTHOR).$(PROJECT)
BREWDIR  = $(shell brew --repo $(AUTHOR)/tap)
DATE    := $(shell date +"%Y-%m-%dT%H:%M:%S%z")

.DEFAULT_GOAL := help

.PHONY: help # See https://tinyurl.com/makefile-autohelp
help: ## Print help for each target
	@awk -v tab=17 'BEGIN{FS="(:.*## |##@ |@## )";c="\033[36m";m="\033[0m";y="  ";a=2;h()}function t(s){gsub(/[ \t]+$$/,"",s);gsub(/^[ \t]+/,"",s);return s}function u(g,d){split(t(g),f," ");for(j in f)printf"%s%s%-"tab"s%s%s\n",y,c,t(f[j]),m,d}function h(){printf"\nUsage:\n%smake %s<target>%s\n\nRecognized targets:\n",y,c,m}/\\$$/{gsub(/\\$$/,"");b=b$$0;next}b{$$0=b$$0;b=""}/^[-a-zA-Z0-9*\/%_. ]+:.*## /{p=sprintf("\n%"(tab+a)"s"y,"");gsub(/\\n/,p);if($$1~/%/&&$$2~/^%:/){n=split($$2,q,/%:|:% */);for(i=2;i<n;i+=2){g=$$1;sub(/%/,q[i],g);u(g,q[i+1])}}else if($$1~/%/&&$$2~/%:[^%]+:[^%]+:%/){d=$$2;sub(/^.*%:/,"",d);sub(/:%.*/,"",d);n=split(d,q,/:/);for(i=1;i<=n;i++){g=$$1;d=$$2;sub(/%/,q[i],g);sub(/%:[^%]+:%/,q[i],d);u(g,d)}}else u($$1,$$2)}/^##@ /{gsub(/\\n/,"\n");if(NF==3)tab=$$2;printf"\n%s\n",$$NF}END{print""}' $(MAKEFILE_LIST) # v1.62

##@ Version management:

.PHONY: version
version: ## Show version numbers from the Xcode project
	@grep -E 'MARKETING_VERSION|CURRENT_PROJECT_VERSION' $(PBXPROJ) | sort -u

.PHONY: bump-patch
bump-patch: ## Bump the version patch level (e.g. 1.27.0 → 1.27.1)
	python3 scripts/bump.py --patch

.PHONY: bump-minor
bump-minor: ## Bump the version minor level (e.g. 1.27.0 → 1.28.0)
	python3 scripts/bump.py --minor

.PHONY: bump-major
bump-major: ## Bump the version major level (e.g. 1.27.0 → 2.0.0)
	python3 scripts/bump.py --major


##@ Building:

.PHONY: translations
translations: ## Update and complete all translations
	claude -p "Bring the .xcstrings file up to date, if necessary. Use the skill file .claude/skills/translations.md"

.PHONY: test
test: ## Run unit tests
	set -o pipefail && \
		xcodebuild test -project $(PROJECT).xcodeproj -scheme $(PROJECT) -destination platform=macOS | \
		xcbeautify --quiet

.PHONY: lint
lint: ## Check source code style
	swiftlint lint Spaceman --no-cache

.PHONY: run
run: ## Start the most recently compiled application bundle
	open ~/Library/Developer/Xcode/DerivedData/$(PROJECT)-*/Build/Products/Debug/$(PROJECT).app || \
		open /Applications/$(PROJECT).app

.PHONY: build
build: $(ARCHIVE) ## Make the archive file

$(ARCHIVE): $(PBXPROJ)
	set -o pipefail && \
		xcodebuild -project $(PROJECT).xcodeproj -scheme $(PROJECT) -configuration Release clean archive -archivePath $(ARCHIVE) | \
		xcbeautify

.PHONY: export
export: $(APPFILE) ## Make the app file

$(APPFILE): $(ARCHIVE)
	xcodebuild -exportArchive -archivePath $(ARCHIVE) -exportOptionsPlist $(PROJECT)/exportOptions.plist -exportPath $(IMAGEDIR)
	@test -d "$(APPFILE)" || { echo $$'\nExport failed: "$(APPFILE)" not found. Check code signing or exportOptions.plist.'; exit 1; }

.PHONY: image
image: $(IMAGE) ## Make the dmg image file

$(IMAGE): $(APPFILE)
	create-dmg \
		--volname "Spaceman Installer"                              \
		--volicon $(IMAGEDIR)/.VolumeIcon.icns                      \
		--background $(IMAGEDIR)/.background/folder-background.png  \
		--window-pos 200 120                                        \
		--window-size 640 440                                       \
		--icon-size 128                                             \
		--icon Spaceman.app 150 170                                 \
		--icon Applications 490 170                                 \
		--hide-extension Spaceman.app                               \
		--app-drop-link 490 170                                     \
		--no-internet-enable                                        \
		$(IMAGE)                                                    \
		$(IMAGEDIR) # source folder

.PHONY: all
all: image ## Make build, export and image


##@ Publishing:

.PHONY: tag
tag: ## Tag the current HEAD with the version from the XCode project
	git tag v$(VERSION)
	git push origin v$(VERSION)

.PHONY: release
release: ## Open Github webpage for creating a release
	open https://github.com/ruittenb/Spaceman/releases/new

.PHONY: appcast
appcast: ## Prepare appcast for publishing
	@echo 'Make sure to create a release on github first!'
	git checkout main
	$(BUILDDIR)/make-appcast.sh > website/appcast.xml
	git add website/appcast.xml
	@printf "\nCreated appcast.xml, now please commit it\n"

.PHONY: publish
publish: ## Publish the main branch appcast on Github Pages
	git subtree push --prefix website origin main:github-pages

.PHONY: publish-force
# git subtree split --prefix website -b github-pages # create a local github-pages branch containing the splitted output folder
# git push -f origin github-pages:github-pages       # force push the github-pages branch to origin
publish-force: ## Publish the main branch appcast on Github Pages (force push)
	git checkout main
	git push --force-with-lease origin `git subtree split --prefix website main`:github-pages


##@ Homebrew:

.PHONY: brew-update
brew-update: ## Update the spaceman.rb file with the correct version
	@cd $(BREWDIR)/Casks &&                                                 \
	awk -v version=$(VERSION) -v shaout="$(shell shasum -a 256 $(IMAGE))" ' \
	/version "[-0-9.alph]*"/ {                                              \
		print "  version \"" version "\""; next                             \
	}                                                                       \
	/sha256/ {                                                              \
		split(shaout, sha);                                                 \
		print "  sha256 \"" sha[1] "\""; next                               \
	} {                                                                     \
		print                                                               \
	}' < spaceman.rb | tee /dev/tty > spaceman.rb.new &&                    \
	mv spaceman.rb.new spaceman.rb
	@echo "Please verify the file spaceman.rb and run 'make brew-publish'"

.PHONY: brew-publish
brew-publish: ## Publish the new spaceman.rb so that homebrew can find it
	cd $(BREWDIR)                            && \
	git commit Casks -m "Version $(VERSION)" && \
	git push


##@ Continuous Integration:

.PHONY: test-ci
test-ci: ## Run unit tests (on GitHub)
	set -o pipefail && \
		xcodebuild test -project $(PROJECT).xcodeproj -scheme $(PROJECT) -destination platform=macOS \
			CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" | \
		xcbeautify --quiet

.PHONY: lint-ci
lint-ci: ## Check source code style (on GitHub)
	swiftlint lint Spaceman --reporter github-actions-logging --no-cache


##@ Documentation:

.PHONY: setup-pillow
setup-pillow: ## Install Pillow, requirement for scripts/add-background.py
	pip3 install Pillow


##@ Defaults:

.PHONY: defaults-clear
defaults-clear: ## Clear app defaults
	defaults delete $(DOMAIN)

.PHONY: defaults-get
defaults-get: ## Show stored app defaults
	@defaults read $(DOMAIN) # spaceNameCache
	@swift scripts/show-space-defaults.swift

.PHONY: defaults-export
defaults-export: ## Backup app defaults to xml file
	mkdir -p $(RCDIR)
	defaults export $(DOMAIN) - > $(RCDIR)/app-defaults.xml
	cp $(RCDIR)/app-defaults.xml $(RCDIR)/app-defaults-$(DATE).xml

.PHONY: defaults-import
defaults-import: ## Restore app defaults from xml file
	defaults import $(DOMAIN) - < $(RCDIR)/app-defaults.xml

