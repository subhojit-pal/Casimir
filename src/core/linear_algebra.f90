module casimir_core_linear_algebra
  use casimir_core_constants, only : dp
  implicit none
  private

  public :: solve_4x4, det2

contains

  subroutine solve_4x4(a_in, b_in, x, info)
    complex(dp), intent(in) :: a_in(4, 4)
    complex(dp), intent(in) :: b_in(4)
    complex(dp), intent(out) :: x(4)
    integer, intent(out) :: info

    complex(dp) :: a(4, 4)
    complex(dp) :: b(4)
    complex(dp) :: factor
    complex(dp) :: temp_row(4)
    complex(dp) :: temp_val
    real(dp) :: best
    integer :: i
    integer :: j
    integer :: k
    integer :: pivot

    a = a_in
    b = b_in
    info = 0

    do k = 1, 4
      pivot = k
      best = abs(a(k, k))
      do i = k + 1, 4
        if (abs(a(i, k)) > best) then
          best = abs(a(i, k))
          pivot = i
        end if
      end do
      if (best <= tiny(1.0_dp)) then
        info = k
        x = (0.0_dp, 0.0_dp)
        return
      end if

      if (pivot /= k) then
        temp_row = a(k, :)
        a(k, :) = a(pivot, :)
        a(pivot, :) = temp_row
        temp_val = b(k)
        b(k) = b(pivot)
        b(pivot) = temp_val
      end if

      do i = k + 1, 4
        factor = a(i, k) / a(k, k)
        a(i, k:4) = a(i, k:4) - factor * a(k, k:4)
        b(i) = b(i) - factor * b(k)
      end do
    end do

    do i = 4, 1, -1
      temp_val = b(i)
      do j = i + 1, 4
        temp_val = temp_val - a(i, j) * x(j)
      end do
      x(i) = temp_val / a(i, i)
    end do
  end subroutine solve_4x4

  pure function det2(a) result(det)
    complex(dp), intent(in) :: a(2, 2)
    complex(dp) :: det

    det = a(1, 1) * a(2, 2) - a(1, 2) * a(2, 1)
  end function det2

end module casimir_core_linear_algebra