string(APPEND CFLAGS " -gopt  -time")
if (compile_threaded)
  string(APPEND CFLAGS " -mp")
endif()

if (NOT DEBUG)
  string(APPEND CFLAGS " -O -Mnofma")
  string(APPEND CXXFLAGS " -O2 -Mnofma")
  # Temporary workaround for nvhpc/25.9 LLVM backend causing non-bit-for-bit
  # restarts; add issue/release-note link here if/when available.
  string(APPEND FFLAGS " -O -Mnofma -MllvmO0")
else()
  string(APPEND CFLAGS " -O0 -Mnofma -g -Wall -Knoieee -traceback")
  string(APPEND CXXFLAGS " -O0 -Mnofma -g -Wall -Knoieee -traceback")
  # Trap invalid and overflow, not divide-by-zero: -Knoieee's fast pow
  # (__fd_pow) raises a spurious divide-by-zero for 0.0**y (y > 0) in
  # surface/coupler code, although the result (0) is correct.
  string(APPEND FFLAGS " -O0 -g -Ktrap=inv,ovf -Mbounds -Knoieee")
endif()

# nvhpc flag policy (CPU and GPU, DEBUG and production): -Knoieee and no FMA
# on all code; GPU code adds -gpu=...,nofma,math_uniform (OPENACC_GPU_FLAGS
# below). math_uniform makes the GPU's math intrinsics match the host's
# default (-Knoieee) routines, so CPU and GPU runs agree bit for bit. Which
# files get -acc is decided only in Depends.nvhpc; everything else -noacc.
# -Mnoflushz -Mnodaz: keep subnormal results and operands on the host, as
# the GPU always does for double precision (CUDA's flush-to-zero is single
# precision only, so -gpu=flushz cannot match). Both -Mflushz and -Mdaz are
# nvfortran's x86_64 defaults; with either, a subnormal intermediate (e.g. a
# sum of two ~1e-308 tendencies) is 0 on the CPU and not on the GPU, and the
# result can differ by a normal-sized amount.
string(APPEND CFLAGS " -Mnofma -Knoieee")
string(APPEND FFLAGS " -Mnofma")

string(APPEND CPPDEFS " -DFORTRANUNDERSCORE -DNO_SHR_VMATH -DNO_R16 -DCPRNVIDIA -DNO_QUAD_PRECISION -DCPRPGI")

set(CXX_LINKER "CXX")
set(FC_AUTO_R8 "-r8")
string(APPEND FFLAGS " -i4 -gopt -time -Mextend -byteswapio -Mnoflushz -Mnodaz -Knoieee")
string(APPEND CXXFLAGS " -Mnoflushz -Mnodaz -Knoieee")
if (COMP_NAME IN_LIST "datm;dlnd;drof;dwav;dice;docn")
  string(APPEND FFLAGS " -Mnovect")
endif()
set(FFLAGS_NOOPT "-O0")
set(FIXEDFLAGS "-Mfixed")
set(FREEFLAGS "-Mfree")
set(HAS_F2008_CONTIGUOUS "FALSE")
set(LDFLAGS "-time -Wl,--allow-multiple-definition")
if (compile_threaded)
  string(APPEND CFLAGS " -mp")
  string(APPEND CXXFLAGS " -mp")
  string(APPEND FFLAGS " -mp")
  string(APPEND LDFLAGS " -mp")
endif()
set(MPICC "mpicc")
set(MPICXX "mpicxx")
set(MPIFC "mpif90")
set(SCC "nvc")
set(SCXX "nvc++")
set(SFC "nvfortran")

if (COMP_NAME STREQUAL mpi-serial)
  string(APPEND CFLAGS " -std=gnu89")
  string(APPEND CXXFLAGS " -std=c++17")
else()
  string(APPEND CFLAGS " -std=gnu99")
  string(APPEND CXXFLAGS " -std=c++17")
endif()

# nvfortran adds an accelerator-runtime hook to every file unless -acc or
# -noacc is explicit. Files built via the generic compile rules get
# neither, so the ambient CRAY_ACCEL_TARGET (from the cuda/* module)
# silently enables it -- causing "undefined reference to __acc_compiled"
# in shared-library components (e.g. csm_share) if a GPU case builds that
# shared pool first. ACC_OFF_FLAG forces -noacc on the generic rules only
# (empty for gnu/intel); OPENACC_GPU_FLAGS stays reserved for the explicit
# GPU-enabled object list (GPU_OBJS in Depends.nvhpc).
set(ACC_OFF_FLAG " -noacc ")
set(OPENACC_GPU_FLAGS " -noacc ")
set(OPENMP_GPU_FLAGS "")
if (OPENACC_GPU_OFFLOAD)
  # xdsl_ccpp's generated GPU data-movement directives (!$acc data/update/
  # enter data, from --directive acc) are wrapped in #ifdef USE_GPU ... #endif
  # in the generated cap; without this define they get preprocessed away
  # even though --directive acc was passed at cap-generation time.
  string(APPEND CPPDEFS " -DUSE_GPU")
endif()
if ((OPENACC_GPU_OFFLOAD OR OPENMP_GPU_OFFLOAD) AND DEBUG)
  # The caps' present()-only data regions around GPU scheme calls (no data
  # movement; they turn residency bugs into "not present" aborts) are wrapped
  # in #ifdef CCPP_GPU_PRESENT_CHECKS: compiled in DEBUG GPU builds only.
  string(APPEND CPPDEFS " -DCCPP_GPU_PRESENT_CHECKS")
endif()
if (GPU_TYPE STREQUAL v100)
  if (OPENACC_GPU_OFFLOAD)
    set(OPENACC_GPU_FLAGS " -acc -gpu=cc70,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
  if (OPENMP_GPU_OFFLOAD)
    set(OPENMP_GPU_FLAGS " -mp=gpu -gpu=cc70,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
endif()
if (GPU_TYPE STREQUAL a100)
  if (OPENACC_GPU_OFFLOAD)
    set(OPENACC_GPU_FLAGS " -acc -gpu=cc80,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
  if (OPENMP_GPU_OFFLOAD)
    set(OPENMP_GPU_FLAGS " -mp=gpu -gpu=cc80,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
endif()
if (GPU_TYPE STREQUAL a10 OR GPU_TYPE STREQUAL a2)
  if (OPENACC_GPU_OFFLOAD)
    set(OPENACC_GPU_FLAGS " -acc -gpu=cc86,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
  if (OPENMP_GPU_OFFLOAD)
    set(OPENMP_GPU_FLAGS " -mp=gpu -gpu=cc86,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
endif()
if (GPU_TYPE STREQUAL h100)
  if (OPENACC_GPU_OFFLOAD)
    set(OPENACC_GPU_FLAGS " -acc -gpu=cc90,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
  if (OPENMP_GPU_OFFLOAD)
    set(OPENMP_GPU_FLAGS " -mp=gpu -gpu=cc90,lineinfo,nofma,math_uniform -Minfo=accel ")
  endif()
endif()
if (OPENACC_GPU_FLAGS)
  string(APPEND LDFLAGS " ${OPENACC_GPU_FLAGS}")
endif()
if (OPENMP_GPU_FLAGS)
  string(APPEND LDFLAGS " ${OPENMP_GPU_FLAGS}")
endif()
