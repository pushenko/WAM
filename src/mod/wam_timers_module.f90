module wam_timers_module
    use mpi
    implicit none

    private
    public :: tpropags_time, implsch_time, mpi_propag_time,  flush_timer, &
              initialization_timer, wavemdl_timer, finaliziation_timer, &
              initmdl_timer, prepare_wind_timer, wamodel_timer,&
              get_wind_timer, source_output_timer, boundary_input_timer,& 
              put_dry_timer, boundary_output_timer, save_output_timer, &
              save_restart_timer
    public :: initialize_timers, start_procedure_timer, stop_procedure_timer, &
              finalize_timers

    real(8) :: tpropags_time = 0.0d0   !! accumulated time in PROPAGS [s]
    real(8) :: implsch_time  = 0.0d0   !! accumulated time in IMPLSCH [s]
    real(8) :: mpi_propag_time = 0.0d0 !! accumulated time in PROPAGS halo exchange + barrier [s]
    real(8) :: flush_timer = 0.0d0     !! accumulated time in flush_timers [s]
    real(8) :: initialization_timer = 0.0d0 !! accumulated time in initialization [s]
    real(8) :: wavemdl_timer = 0.0d0 !! accumulated time in WAVEMDL [s]
    real(8) :: finaliziation_timer = 0.0d0 !! accumulated time in finalization [s]
    real(8) :: initmdl_timer = 0.0d0 !! accumulated time in INITMDL [s]
    real(8) :: prepare_wind_timer = 0.0d0 !! accumulated time in PREPARE_WIND [s]
    real(8) :: wamodel_timer = 0.0d0 !! accumulated time in WAMODEL [s]
    real(8) :: get_wind_timer = 0.0d0 !! accumulated time in GET_WIND [s]
    real(8) :: source_output_timer = 0.0d0 !! accumulated time
    real(8) :: boundary_input_timer = 0.0d0 !! accumulated time
    real(8) :: put_dry_timer = 0.0d0 !! accumulated
    real(8) :: boundary_output_timer = 0.0d0 !! accumulated time
    real(8) :: save_output_timer = 0.0d0 !! accumulated time
    real(8) :: save_restart_timer = 0.0d0 !! accumulated time
contains

    subroutine initialize_timers()
        tpropags_time = 0.0d0
        implsch_time  = 0.0d0
        mpi_propag_time = 0.0d0
        flush_timer = 0.0d0
        initialization_timer = 0.0d0
        wavemdl_timer = 0.0d0
        finaliziation_timer = 0.0d0
        initmdl_timer = 0.0d0
        prepare_wind_timer = 0.0d0
        wamodel_timer = 0.0d0
        get_wind_timer = 0.0d0
        source_output_timer = 0.0d0
        boundary_input_timer = 0.0d0
        put_dry_timer = 0.0d0
        boundary_output_timer = 0.0d0
        save_output_timer = 0.0d0
        save_restart_timer = 0.0d0
    end subroutine initialize_timers

    !> timer accumulates -t_start ... +t_stop  => elapsed time
    subroutine start_procedure_timer(timer)
        real(8), intent(inout) :: timer
        timer = timer - MPI_Wtime()
    end subroutine start_procedure_timer

    subroutine stop_procedure_timer(timer)
        real(8), intent(inout) :: timer
        timer = timer + MPI_Wtime()
    end subroutine stop_procedure_timer

    !> print min/avg/max over ranks (must be called before MPI_Finalize)
    subroutine finalize_timers()
        call report('INITIALIZATION',  initialization_timer, 0)
        call report('WAVEMDL',         wavemdl_timer,        0)
        call report('INITMDL',         initmdl_timer,        1)
        call report('PREPARE_WIND',    prepare_wind_timer,   1)
        call report('WAMODEL',         wamodel_timer,        1)
        call report('PROPAGS',         tpropags_time + mpi_propag_time, 2)  !! inclusive
        call report('MPI_PROPG',       mpi_propag_time,      3)
        call report('GET_WIND',        get_wind_timer,       2)
        call report('IMPLSCH',         implsch_time,         2)
        call report('SOURCE_OUTPUT',   source_output_timer,  2)
        call report('BOUNDARY_INPUT',  boundary_input_timer, 2)
        call report('PUT_DRY',         put_dry_timer,        2)
        call report('BOUNDARY_OUTPUT', boundary_output_timer,2)
        call report('SAVE_OUTPUT',     save_output_timer,    2)
        call report('SAVE_RESTART',    save_restart_timer,   2)
        call report('FLUSH',           flush_timer,          0)
    end subroutine finalize_timers

    subroutine report(name, t, level)
        character(len=*), intent(in) :: name
        real(8),          intent(in) :: t
        integer,          intent(in) :: level     !! nesting depth (0 = top)
        character(len=24) :: label               !! fixed length => left-aligned
        real(8) :: tmin, tmax, tsum
        integer :: rank, nproc, ierr

        label = repeat('  ', level) // name

        call MPI_Comm_rank(MPI_COMM_WORLD, rank, ierr)
        call MPI_Comm_size(MPI_COMM_WORLD, nproc, ierr)
        call MPI_Reduce(t, tmin, 1, MPI_DOUBLE_PRECISION, MPI_MIN, 0, MPI_COMM_WORLD, ierr)
        call MPI_Reduce(t, tmax, 1, MPI_DOUBLE_PRECISION, MPI_MAX, 0, MPI_COMM_WORLD, ierr)
        call MPI_Reduce(t, tsum, 1, MPI_DOUBLE_PRECISION, MPI_SUM, 0, MPI_COMM_WORLD, ierr)
        if (rank == 0) then
            write(*,'(A,A,3(A,F12.3))') ' TIMER ', label, '  min:', tmin, &
                '  avg:', tsum/nproc, '  max:', tmax
        end if
    end subroutine report

end module wam_timers_module
