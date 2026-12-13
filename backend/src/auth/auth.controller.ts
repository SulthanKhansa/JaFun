import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Post,
  UseGuards,
} from '@nestjs/common';
import { AuthService } from './auth.service';
import { CurrentUser } from './decorators/current-user.decorator';
import { KirimUlangOtpDto } from './dto/kirim-ulang-otp.dto';
import { LoginAdminDto } from './dto/login-admin.dto';
import { LoginGuruDto } from './dto/login-guru.dto';
import { LoginSiswaDto } from './dto/login-siswa.dto';
import { RegisterGuruDto } from './dto/register-guru.dto';
import { RegisterSiswaDto } from './dto/register-siswa.dto';
import { VerifyOtpDto } from './dto/verify-otp.dto';
import { JwtAuthGuard, type JwtPayload } from './guards/jwt-auth.guard';

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('register/siswa')
  registerSiswa(@Body() dto: RegisterSiswaDto) {
    return this.authService.registerSiswa(dto);
  }

  @Post('register/guru')
  registerGuru(@Body() dto: RegisterGuruDto) {
    return this.authService.registerGuru(dto);
  }

  @HttpCode(HttpStatus.OK)
  @Post('verify-otp')
  verifikasiOtp(@Body() dto: VerifyOtpDto) {
    return this.authService.verifikasiOtp(dto);
  }

  @HttpCode(HttpStatus.OK)
  @Post('otp/kirim-ulang')
  kirimUlangOtp(@Body() dto: KirimUlangOtpDto) {
    return this.authService.kirimUlangOtp(dto);
  }

  @HttpCode(HttpStatus.OK)
  @Post('login/siswa')
  loginSiswa(@Body() dto: LoginSiswaDto) {
    return this.authService.loginSiswa(dto);
  }

  @HttpCode(HttpStatus.OK)
  @Post('login/guru')
  loginGuru(@Body() dto: LoginGuruDto) {
    return this.authService.loginGuru(dto);
  }

  @HttpCode(HttpStatus.OK)
  @Post('login/admin')
  loginAdmin(@Body() dto: LoginAdminDto) {
    return this.authService.loginAdmin(dto);
  }

  @UseGuards(JwtAuthGuard)
  @Get('me')
  me(@CurrentUser() user: JwtPayload) {
    return this.authService.me(user.sub);
  }
}
