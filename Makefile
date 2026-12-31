# Raccourcis de développement. Prérequis : Xcode 26+, XcodeGen et SwiftLint (`make bootstrap`).

PROJECT      := KeepAwake.xcodeproj
SCHEME       := KeepAwake
DERIVED_DATA := build/DerivedData
CONFIG       ?= Release
LSREGISTER   := /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

.PHONY: bootstrap project build test coverage lint format l10n-check arch-check scripts-test release-zip cask-lint install clean

bootstrap: ## Installe les outils de build via Homebrew
	brew install xcodegen swiftlint

project: ## Génère KeepAwake.xcodeproj depuis project.yml
	xcodegen generate

build: project ## Compile l'app (binaire universel en Release)
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIG) \
		-derivedDataPath $(DERIVED_DATA) -destination 'generic/platform=macOS' build

test: ## Lance les tests du package KeepAwakeKit
	swift test --package-path Packages/KeepAwakeKit

coverage: ## Tests avec couverture, échoue si KeepAwakeCore est sous 90 %
	swift test --package-path Packages/KeepAwakeKit --enable-code-coverage
	scripts/check-core-coverage.py "$$(swift test --package-path Packages/KeepAwakeKit --show-codecov-path)" 90

lint: ## SwiftLint + swift-format en mode strict
	swiftlint lint --strict --quiet
	swift format lint --strict --recursive App ControlExtension Packages/KeepAwakeKit/Sources Packages/KeepAwakeKit/Tests Packages/KeepAwakeKit/Package.swift

format: ## Reformate le code avec swift-format
	swift format format --in-place --recursive App ControlExtension Packages/KeepAwakeKit/Sources Packages/KeepAwakeKit/Tests Packages/KeepAwakeKit/Package.swift

l10n-check: project ## Vérifie que chaque chaîne est traduite en français
	rm -rf build/l10n
	xcodebuild -exportLocalizations -project $(PROJECT) -localizationPath build/l10n -exportLanguage fr -quiet
	scripts/check-localizations.py build/l10n/*.xcloc/Localized\ Contents/*.xliff

arch-check: ## Vérifie que KeepAwakeCore n'importe que Foundation
	scripts/check-core-imports.sh

scripts-test: ## Teste les scripts de contrôle
	scripts/test-check-no-debug-menu.sh

release-zip: ## Construit l'archive distribuable : make release-zip VERSION=1.2.3
	scripts/package-release.sh $(VERSION)

cask-lint: ## Vérifie le cask Homebrew (brew style + brew audit)
	scripts/lint-cask.sh

install: build ## Installe la build Release dans /Applications et la lance
	-osascript -e 'tell application id "fr.babeuloula.keepawake" to quit'
	rm -rf /Applications/KeepAwake.app
	ditto $(DERIVED_DATA)/Build/Products/Release/KeepAwake.app /Applications/KeepAwake.app
	@# ditto conserve les dates : sans `touch`, macOS garde en cache l'icône d'une ancienne copie.
	touch /Applications/KeepAwake.app
	@# Une seule copie connue du système : sinon la galerie des commandes peut utiliser celle du dossier de build.
	$(LSREGISTER) -u $(DERIVED_DATA)/Build/Products/Release/KeepAwake.app
	$(LSREGISTER) -f -R /Applications/KeepAwake.app
	open /Applications/KeepAwake.app

clean:
	rm -rf build Packages/KeepAwakeKit/.build $(PROJECT)
