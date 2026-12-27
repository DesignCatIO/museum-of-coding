#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
command -v julia >/dev/null || { echo 'Julia 1.13 is required' >&2; exit 1; }
for resource in Project.toml Manifest.toml src/app.jl src/Notebook.jl src/paper.css; do
    [ -r "$root/$resource" ] || { echo "Missing $resource" >&2; exit 1; }
done
export JULIA_DEPOT_PATH="$root/.depot:"
export JULIA_NUM_PRECOMPILE_TASKS=1
export JULIA_NUM_THREADS=1
export OPENBLAS_NUM_THREADS=1
julia --startup-file=no --project="$root" -e '
    using Pkg
    Pkg.instantiate()
    Pkg.precompile()
    include(joinpath(dirname(Base.active_project()), "src", "Notebook.jl"))
    @assert Notebook.calculate("1/3*3") == 1
'
mkdir -p "$root/bin"
cat > "$root/bin/calc-gui" <<'LAUNCH'
#!/bin/sh
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
export JULIA_DEPOT_PATH="$root/.depot:"
export OPENBLAS_NUM_THREADS=1
exec julia --startup-file=no --threads=1 --project="$root" "$root/src/app.jl"
LAUNCH
chmod +x "$root/bin/calc-gui"
printf '%s\n' "$root/bin/calc-gui"
