path: Makefile
# Project:MPEGTS-Docker-Pipeline Component:Makefile Version:v0.1.0
VERSION ?= v0.1.0
IMAGE_NAME ?= mpegts-teletext-pipeline
DIST_DIR := dist

.PHONY: build run clean dist release-patch release-minor release-major

build:
	docker build -t $(IMAGE_NAME) .

run:
	docker run --rm -v $$PWD/export_data:/data $(IMAGE_NAME) /data/input.ts

clean:
	rm -rf $(DIST_DIR)

dist: $(DIST_DIR)/MPEGTS-Docker-Pipeline-$(VERSION).tar.gz

$(DIST_DIR)/MPEGTS-Docker-Pipeline-$(VERSION).tar.gz:
	mkdir -p $(DIST_DIR)
	tar --exclude-vcs --exclude='./$(DIST_DIR)' -czf $@ .
	sha256sum $@ > $@.sha256

release-patch:
	@CURRENT="$(VERSION)"; \
	NEXT_VERSION=$$(python3 - << 'EOF2'
v = "$(VERSION)".lstrip("v")
major, minor, patch = map(int, v.split("."))
patch += 1
print("v%d.%d.%d" % (major, minor, patch))
EOF2
); \
	echo "Releasing patch $$NEXT_VERSION"; \
	$(MAKE) dist VERSION=$$NEXT_VERSION; \
	git tag $$NEXT_VERSION; \
	git push origin $$NEXT_VERSION; \
	git push origin main

release-minor:
	@CURRENT="$(VERSION)"; \
	NEXT_VERSION=$$(python3 - << 'EOF3'
v = "$(VERSION)".lstrip("v")
major, minor, patch = map(int, v.split("."))
minor += 1
patch = 0
print("v%d.%d.%d" % (major, minor, patch))
EOF3
); \
	echo "Releasing minor $$NEXT_VERSION"; \
	$(MAKE) dist VERSION=$$NEXT_VERSION; \
	git tag $$NEXT_VERSION; \
	git push origin $$NEXT_VERSION; \
	git push origin main

release-major:
	@CURRENT="$(VERSION)"; \
	NEXT_VERSION=$$(python3 - << 'EOF4'
v = "$(VERSION)".lstrip("v")
major, minor, patch = map(int, v.split("."))
major += 1
minor = 0
patch = 0
print("v%d.%d.%d" % (major, minor, patch))
EOF4
); \
	echo "Releasing major $$NEXT_VERSION"; \
	$(MAKE) dist VERSION=$$NEXT_VERSION; \
	git tag $$NEXT_VERSION; \
	git push origin $$NEXT_VERSION; \
	git push origin main

