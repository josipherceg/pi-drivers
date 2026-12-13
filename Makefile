# Builds every module folder. Runs on the Pi (scripts/pi.sh build calls it there).
# New module: create a folder with <name>.c and a Makefile, then add the name here.
MODULES := hello myled

all: $(MODULES)

$(MODULES):
	$(MAKE) -C $@

clean:
	@for m in $(MODULES); do $(MAKE) -C $$m clean; done

.PHONY: all clean $(MODULES)
