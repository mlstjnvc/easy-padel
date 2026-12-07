# Easy Padel — Connect IQ build shortcuts.
# Usage: make build | run | test | package | key   (other watch: make run DEVICE=fenix6xpro)

CIQ_SDK ?= $(shell cat "$(HOME)/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" 2>/dev/null)
BIN     := $(CIQ_SDK)/bin
DEVICE  ?= fenix7
KEY     ?= developer_key.der
TYPECHECK ?= 3

# One folder per watch, so switching DEVICE never reuses another watch's build.
OUT      := bin/$(DEVICE)
APP      := $(OUT)/EasyPadel.prg
TEST_APP := $(OUT)/EasyPadel-test.prg
SOURCES  := $(shell find source test resources -type f) manifest.xml monkey.jungle

MONKEYC  := "$(BIN)/monkeyc" -f monkey.jungle -y $(KEY) -l $(TYPECHECK)

.PHONY: build run test package key sim clean

build: $(APP)

$(APP): $(SOURCES) | $(KEY)
	@mkdir -p $(OUT)
	$(MONKEYC) -d $(DEVICE) -o $@ -w

$(TEST_APP): $(SOURCES) | $(KEY)
	@mkdir -p $(OUT)
	$(MONKEYC) -d $(DEVICE) -o $@ -w --unit-test

# Start the simulator if it is not already running, then wait until it accepts connections.
sim:
	@pgrep -f "ConnectIQ.app/Contents/MacOS/simulator" >/dev/null || ("$(BIN)/connectiq" >/dev/null 2>&1 &)
	@sleep 3

run: build sim
	"$(BIN)/monkeydo" $(APP) $(DEVICE)

# Runs unit tests inside the simulator. Fails if any test fails or none ran.
test: $(TEST_APP) sim
	@# A still-attached `make run` session blocks the simulator; detach it first.
	@pkill -f "monkeydo bin/" 2>/dev/null; pkill -f "monkeydodeux" 2>/dev/null; true
	@"$(BIN)/monkeydo" $(TEST_APP) $(DEVICE) -t 2>&1 | tee $(OUT)/test-output.txt
	@# The simulator sometimes returns nothing when it was busy running the app; retry once.
	@grep -q "^RESULTS" $(OUT)/test-output.txt || (sleep 2; "$(BIN)/monkeydo" $(TEST_APP) $(DEVICE) -t 2>&1 | tee $(OUT)/test-output.txt)
	@grep -qE "^PASSED" $(OUT)/test-output.txt && ! grep -qE "^(FAILED|ERROR)" $(OUT)/test-output.txt

package: | $(KEY)
	@mkdir -p bin
	$(MONKEYC) -e -r -o bin/EasyPadel.iq -w

$(KEY):
	@echo "Missing $(KEY). Run: make key" && exit 1

key:
	@test -f $(KEY) && echo "$(KEY) already exists" || ( \
		openssl genrsa -out developer_key.pem 4096 && \
		openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out $(KEY) -nocrypt )

clean:
	rm -rf bin
