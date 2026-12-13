.PHONY: test demo grafico clean

export LC_ALL := C.UTF-8

# tclsh de home (~/tcl) se existir; senão o do PATH (CI: apt tcl)
TCLSH ?= $(shell if [ -x "$$HOME/tcl/bin/tclsh8.6" ]; then echo "$$HOME/tcl/bin/tclsh8.6"; elif [ -x "$$HOME/tcl/bin/tclsh" ]; then echo "$$HOME/tcl/bin/tclsh"; else echo tclsh; fi)
TCL_LIB_HOME := $(wildcard $(HOME)/tcl/lib/tcl8.6)
ifneq ($(TCL_LIB_HOME),)
export TCL_LIBRARY ?= $(TCL_LIB_HOME)
export LD_LIBRARY_PATH := $(HOME)/tcl/lib:$(LD_LIBRARY_PATH)
endif

test:
	$(TCLSH) tests/testes.tcl

demo:
	./bin/ara355 demo

grafico:
	$(TCLSH) tools/gerar_svg.tcl

clean:
	rm -rf build
