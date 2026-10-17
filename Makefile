app = hey

test:
	rspec

# Go cross-compiles one binary per platform. A Ruby app has no such step, so
# the equivalent artifact is a single source archive.
release:
	mkdir -p ./dist
	tar -czf ./dist/$(app).tar.gz exe lib Gemfile Gemfile.lock LICENSE README.md

upload:
	gsutil -m cp -r ./dist/* gs://hey-releases/

release-upload: release upload

.PHONY: test release upload release-upload
