#!/usr/bin/env bash
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LP="$DIR/lib/sdma:$DIR/lib/sys:$DIR/lib:$DIR/lib/llvm/lib:$DIR/lib/rocm_sysdeps/lib"
export ROCBLAS_TENSILE_LIBPATH="$DIR/lib/rocblas/library/gfx803"
export STRATA_PIN_GUARD="${STRATA_PIN_GUARD:-0}"
export STRATA_ARENA_PIN_GIB="${STRATA_ARENA_PIN_GIB:-none}"
export STRATA_VERIFY_TIMEOUT_S="${STRATA_VERIFY_TIMEOUT_S:-90}"
# speed mode: performance (all Polaris kernels, the default) or normal (Strata's own); set in the interface, by STRATA_GFX803_MODE, or in the file "speed-mode"
MODE="${STRATA_GFX803_MODE:-}"
[ -n "$MODE" ] || { [ -r "$DIR/../speed-mode" ] && read -r MODE < "$DIR/../speed-mode"; } || MODE=performance
K=1; [ "$MODE" = normal ] && K=0
export STRATA_GFX803_GEMM="${STRATA_GFX803_GEMM:-$K}"
export STRATA_GFX803_I8="${STRATA_GFX803_I8:-$K}"
export STRATA_GFX803_ATTN="${STRATA_GFX803_ATTN:-$K}"
export STRATA_HC_Q8="${STRATA_HC_Q8:-$K}"
export HSA_ENABLE_SDMA="${HSA_ENABLE_SDMA:-1}"
export ROC_CPU_WAIT_FOR_SIGNAL="${ROC_CPU_WAIT_FOR_SIGNAL:-1}"
export STRATA_RESIDENT_HEADROOM_GIB="${STRATA_RESIDENT_HEADROOM_GIB:-1.5}"
export STRATA_ARENA_LOCK="${STRATA_ARENA_LOCK:-0}"
export STRATA_VERIFY_ASYNC_LAUNCH="${STRATA_VERIFY_ASYNC_LAUNCH:-1}"
exec "$DIR/lib/sys/ld-linux-x86-64.so.2" --inhibit-cache --library-path "$LP" "$DIR/bin/strata" "$@"
