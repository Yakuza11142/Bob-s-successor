use core::panic::PanicInfo;

#[cfg(not(test))]
#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {
        core::hint::spin_loop();
    }
}

#[inline]
pub fn sqrt_f32(x: f32) -> f32 {
    if x <= 0.0_f32 || !x.is_finite() {
        return 0.0_f32;
    }
    let mut i = x.to_bits();
    i = 0x1fbd_1df5_u32.wrapping_add(i >> 1);
    let mut y = f32::from_bits(i);
    for _ in 0..3 {
        y = 0.5_f32 * (y + (x / y));
    }
    y
}

#[inline]
pub fn atan2_f32(y: f32, x: f32) -> f32 {
    const PI: f32 = 3.1415927_f32;
    const HALF_PI: f32 = 1.5707963_f32;

    if x == 0.0_f32 {
        if y > 0.0_f32 {
            return HALF_PI;
        }
        if y < 0.0_f32 {
            return -HALF_PI;
        }
        return 0.0_f32;
    }

    let abs_x = if x < 0.0_f32 { -x } else { x };
    let abs_y = if y < 0.0_f32 { -y } else { y };

    let (num, den, base_offset) = if abs_y <= abs_x {
        (abs_y, abs_x, 0.0_f32)
    } else {
        (abs_x, abs_y, HALF_PI)
    };

    let t = num / den;
    let t2 = t * t;
    let atan_reduced = t
        * (1.0_f32 - 0.33333334_f32 * t2 + 0.2_f32 * t2 * t2
            - 0.14285715_f32 * t2 * t2 * t2);
    let mut angle = if base_offset != 0.0_f32 {
        HALF_PI - atan_reduced
    } else {
        atan_reduced
    };

    if x < 0.0_f32 {
        angle = PI - angle;
    }
    if y < 0.0_f32 {
        angle = -angle;
    }
    angle
}

#[inline]
pub fn cos_f32(mut x: f32) -> f32 {
    const TWO_PI: f32 = 6.2831855_f32;
    const PI: f32 = 3.1415927_f32;
    const HALF_PI: f32 = 1.5707963_f32;

    if !x.is_finite() {
        return 1.0_f32;
    }
    while x > PI {
        x -= TWO_PI;
    }
    while x < -PI {
        x += TWO_PI;
    }

    let mut sign = 1.0_f32;
    if x > HALF_PI {
        x = PI - x;
        sign = -1.0_f32;
    } else if x < -HALF_PI {
        x = -PI - x;
        sign = -1.0_f32;
    }

    let x2 = x * x;
    sign * (1.0_f32 - 0.5_f32 * x2 + 0.041666668_f32 * x2 * x2 - 0.0013888889_f32 * x2 * x2 * x2)
}

#[inline]
pub fn sin_f32(x: f32) -> f32 {
    const HALF_PI: f32 = 1.5707963_f32;
    cos_f32(x - HALF_PI)
}
