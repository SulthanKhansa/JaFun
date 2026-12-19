import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Ip,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { Throttle, ThrottlerGuard } from '@nestjs/throttler';
import { AuthService } from './auth.service';
import { CurrentUser } from './decorators/current-user.decorator';
import { GoogleLoginDto } from './dto/google-login.dto';
import { KirimUlangOtpDto } from './dto/kirim-ulang-otp.dto';
import { LoginAdminDto } from './dto/login-admin.dto';
import { LoginGuruDto } from './dto/login-guru.dto';
import { LoginSiswaDto } from './dto/login-siswa.dto';
import { LupaPasswordDto } from './dto/lupa-password.dto';
import { RegisterGuruDto } from './dto/register-guru.dto';
import { RegisterSiswaDto } from './dto/register-siswa.dto';
import { ResetPasswordDto } from './dto/reset-password.dto';
import { UpdateProfilDto } from './dto/update-profil.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { JwtAuthGuard, type JwtPayload } from './guards/jwt-auth.guard';

const THROTTLE_AUTH = { default: { limit: 10, ttl: 60_000 } };
// Satu sekolah sering berbagi satu IP. Login siswa/guru/Google dibuat longgar
// per IP, sedangkan brute force per akun ditangani AuthService.
const THROTTLE_LOGIN = { default: { limit: 120, ttl: 60_000 } };

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('register/siswa')
  registerSiswa(@Body() dto: RegisterSiswaDto) {
    return this.authService.registerSiswa(dto);
  }

  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('register/guru')
  registerGuru(@Body() dto: RegisterGuruDto) {
    return this.authService.registerGuru(dto);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('verify-otp')
  verifikasiOtp(@Body() dto: VerifyOtpDto) {
    return this.authService.verifikasiOtp(dto);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('otp/kirim-ulang')
  kirimUlangOtp(@Body() dto: KirimUlangOtpDto) {
    return this.authService.kirimUlangOtp(dto);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_LOGIN)
  @Post('login/siswa')
  loginSiswa(@Body() dto: LoginSiswaDto, @Ip() ip: string) {
    return this.authService.loginSiswa(dto, ip);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_LOGIN)
  @Post('login/guru')
  loginGuru(@Body() dto: LoginGuruDto, @Ip() ip: string) {
    return this.authService.loginGuru(dto, ip);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('login/admin')
  loginAdmin(@Body() dto: LoginAdminDto, @Ip() ip: string) {
    return this.authService.loginAdmin(dto, ip);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('lupa-password')
  lupaPassword(@Body() dto: LupaPasswordDto) {
    return this.authService.lupaPassword(dto);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_AUTH)
  @Post('reset-password')
  resetPassword(@Body() dto: ResetPasswordDto) {
    return this.authService.resetPassword(dto);
  }

  @HttpCode(HttpStatus.OK)
  @UseGuards(ThrottlerGuard)
  @Throttle(THROTTLE_LOGIN)
  @Post('google')
  masukDenganGoogle(@Body() dto: GoogleLoginDto) {
    return this.authService.masukDenganGoogle(dto);
  }

  @UseGuards(JwtAuthGuard)
  @Patch('profil')
  perbaruiProfil(
    @CurrentUser() user: JwtPayload,
    @Body() dto: UpdateProfilDto,
  ) {
    return this.authService.perbaruiProfil(user.sub, dto);
  }

  @UseGuards(JwtAuthGuard)
  @Get('me')
  me(@CurrentUser() user: JwtPayload) {
    return this.authService.me(user.sub);
  }
}
