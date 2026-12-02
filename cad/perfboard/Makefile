# Perfboard variant. Exports the printable parts to stl/, runs the collision check, renders
# the pictures for hardware/perfboard.md. Needs OpenSCAD 2024+ (manifold backend).
OPENSCAD ?= $(shell command -v openscad 2>/dev/null || echo /Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD)
FLAGS = --backend=manifold
SRC = params.scad wiring.scad common.scad
# Optional text engraved on the lid, e.g. make LABEL="Night Reader". Default: label in lid.scad.
LABEL ?=
LABEL_FLAG = $(if $(LABEL),-D 'label="$(LABEL)"')

PARTS = tub lid buttons fit_test
STLS  = $(addprefix stl/,$(addsuffix .stl,$(PARTS)))

all: $(STLS) check

stl/%.stl: %.scad $(SRC)
	@mkdir -p stl
	$(OPENSCAD) $(FLAGS) -D print=true $(LABEL_FLAG) -o $@ $<

stl/fit_test.stl: tub.scad

# A label from the command line always re-exports the lid.
stl/lid.stl: $(if $(LABEL),FORCE)
FORCE:

# printcheck.py needs numpy: the first python3 that has it, else uv fetches it.
NUMPY_PY := $(shell python3 -c "import numpy" 2>/dev/null && echo python3 || echo "uv run --no-project --with numpy python")

# Collisions and one-piece parts (check.py), then printability of every STL in its print
# orientation: nothing may start in the air or hang on a thin remainder (printcheck.py).
check: $(SRC) tub.scad lid.scad buttons.scad check.py printcheck.py $(STLS)
	python3 check.py "$(OPENSCAD)"
	$(NUMPY_PY) printcheck.py $(STLS)

# Pictures (docs/img/perfboard-*.png) and the diagrams (docs/img/perfboard-*.svg: inside view,
# perfboard both sides, layer stack)
IMG = ../../docs/img
PIC0 = $(OPENSCAD) $(FLAGS) --viewall --autocenter --colorscheme=Tomorrow
PIC = $(PIC0) --imgsize=1600,1200
BACK  = 0,0,0,25,0,-20,0
FRONT = 0,0,0,145,0,200,0
TOP   = 0,0,0,0,0,0,0

png: $(SRC) tub.scad lid.scad buttons.scad assembly.scad
	@mkdir -p $(IMG)
	$(PIC) -D 'view="closed"'   --camera=$(FRONT) -o $(IMG)/perfboard-front.png assembly.scad
	$(PIC) -D 'view="open"'     --camera=$(BACK)  -o $(IMG)/perfboard-open.png assembly.scad
	$(PIC) -D 'view="exploded"' --camera=0,0,0,60,0,-30,0 -o $(IMG)/perfboard-exploded.png assembly.scad
	$(PIC) --camera=$(BACK) -o $(IMG)/perfboard-fit-test.png fit_test.scad

svg: wiring.scad params.scad layout.py
	python3 layout.py "$(OPENSCAD)" $(IMG)

clean:
	rm -rf stl

.PHONY: all check png svg clean FORCE
