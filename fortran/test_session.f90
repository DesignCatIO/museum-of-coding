program test_session
    use engine
    use session
    implicit none
    type(instrument) :: panel
    character(20) :: m, e
    integer :: i

    call panel%submit('1.25D+03/5')
    if (.not. panel%committed .or. panel%ans /= 250) error stop 'initial result'
    if (continuation('1') /= '' .or. continuation('/') /= 'Ans') error stop 'continuation'
    call panel%submit('Ans+1')
    if (panel%count /= 1) error stop 'duplicate submission'
    call recovery('sqrt(-1)')
    call recovery('10^999')
    call recovery('7/0')
    call panel%edit()
    call panel%submit('1/3')
    call check(panel%ans,.false.,'+0.3333333333','')
    call panel%edit()
    call panel%submit(continuation('*')//'*3')
    if (abs(panel%ans-1) > epsilon(1.0_dp)) error stop 'lost working precision'
    if (panel%ledger(2)%text /= '1/3') error stop 'history'
    call check(0.0_dp,.false.,'+0','')
    call check(-12345.75_dp,.false.,'-12345.75','')
    call check(0.001234567891_dp,.false.,'+0.001234567891','')
    call check(1.0e-4_dp,.false.,'+1.000000000','D-004')
    call check(1.0e-292_dp,.true.,'+1.000000000','D-292')
    call check(250.0_dp,.true.,'+2.500000000','D+002')
    call check(1234567890.0_dp,.false.,'+1234567890','')
    call check(1.0e10_dp,.false.,'+1.000000000','D+010')
    call check(huge(1.0_dp),.false.,'+1.797693135','D+308')
    panel%degrees = .false.
    do i = 1, rows+1
        call panel%edit()
        call panel%submit('Ans+1')
    end do
    if (panel%ledger(rows)%degrees .or. panel%ledger(rows)%value /= 3) error stop 'bounded log'
    panel = instrument()
    call panel%submit("tan(90)")
    panel%degrees = .false.
    call panel%submit("tan(90)")
    if (.not. panel%committed) error stop "RAD retry"
    panel%degrees = .true.
    call panel%submit("tan(90)")
    if (panel%committed .or. panel%error == "" .or. panel%count /= 1) error stop "DEG retry"
    call panel%submit('−π×2÷2')
    if (panel%ans /= -pi .or. panel%ledger(1)%text /= '-pi*2/2') error stop 'pasted mathematical symbols'
    if (char_count('−π×2÷2') /= 6) error stop 'UTF-8 caret position'
    call panel%edit()
    call panel%submit(repeat('1',limit+1))
    if (panel%error == '' .or. panel%ans /= -pi) error stop 'input cut off'
    print '(a)', 'Session tests passed'
contains
    subroutine recovery(text)
        character(*), intent(in) :: text
        call panel%edit()
        call panel%submit(text)
        if (panel%committed .or. panel%error == '' .or. panel%ans /= 250) error stop 'bad error state'
        if (panel%count /= 1) error stop 'logged error'
        call panel%edit()
        if (panel%error /= '') error stop 'failed to clear error'
    end subroutine

    subroutine check(x, sci, expect_m, expect_e)
        real(dp), intent(in) :: x
        logical, intent(in) :: sci
        character(*), intent(in) :: expect_m, expect_e
        call readout(x, sci, m, e)
        if (m /= expect_m .or. e /= expect_e) error stop 'display '//trim(m)//' '//trim(e)
    end subroutine
end program
