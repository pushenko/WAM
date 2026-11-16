#!/bin/bash
#
# ==> WAM model CPU submission - North Sea (NWS) case
#     Same executable as the Black Sea run (bin/wam), separate input/ and tempsg/
#
#SBATCH --job-name=wam_nws_cpu     # Specify job name
#SBATCH --partition=compute        # Specify partition name
#SBATCH --nodes=2                  # Specify number of nodes
#SBATCH --ntasks-per-node=128      # Specify number of (MPI) tasks on each node
#SBATCH --cpus-per-task=1          # One core per MPI task (WAM is pure MPI)
#SBATCH --hint=nomultithread       # Use physical cores only, no SMT siblings
#SBATCH --exclusive                # https://slurm.schedmd.com/sbatch.html#OPT_exclusive
#SBATCH --mem=0                    # Request all memory available on all nodes
#SBATCH --time=04:00:00            # Set a limit on the total run time
#SBATCH --account=ka1298           # Charge resources on this project account
#SBATCH --output=logs/wam_nws.o%j       # File name for standard output
#SBATCH --error=logs/wam_nws.e%j        # File name for standard error

ulimit -s 204800

module purge
module load nvhpc/24.7-gcc-11.2.0
module load openmpi/4.1.5-nvhpc-24.7
module load netcdf-c/main-openmpi-4.1.5-nvhpc-24.7
module load netcdf-fortran/4.6.1-openmpi-4.1.5-nvhpc-24.7

# same MPI settings as submit_wam_gpu.sh in this directory
export OMPI_MCA_pml=ucx
export OMPI_MCA_osc=ucx
export OMPI_MCA_btl="self"
export OMPI_MCA_coll="^ml,hcoll"
export OMPI_MCA_io="^ompio"
export UCX_HANDLE_ERRORS="bt"
export UCX_TLS="shm,rc_mlx5,rc_x,self"
export UCX_UNIFIED_MODE="y"
export MALLOC_TRIM_THRESHOLD_=-1

DIST=${DIST:-block:block}
nnodes=${SLURM_JOB_NUM_NODES:-1}
tpn=${SLURM_NTASKS_PER_NODE:-128}
ntasks=$((nnodes * tpn))

echo "Job ${SLURM_JOB_ID} on nodes: ${SLURM_JOB_NODELIST}"
echo "nodes=${nnodes} tasks/node=${tpn} total=${ntasks} distribution=${DIST}"

cdir=/work/ka1298/b384016/sprint_WAM4CPU/test_cpu_nvhpc/WAM
work=${cdir}
case_dir=${cdir}/cases/NWS

# stop here if the case tempsg is missing, so the rm below never runs elsewhere
cd ${case_dir}/tempsg || exit 1
rm -f ./*

cp ${case_dir}/input/WAM_User .
ln -s ${case_dir}/input/Grid_info_NWS_FINE .
cp ${cdir}/bin/wam .

srun -l --kill-on-bad-exit=1 \
     --nodes=${nnodes} \
     --ntasks=${ntasks} \
     --ntasks-per-node=${tpn} \
     --cpus-per-task=1 \
     --hint=nomultithread \
     --distribution=${DIST} \
     --cpu_bind=verbose,cores \
     --propagate=STACK \
     ./wam
