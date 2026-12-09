import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { GuruController } from './guru.controller';
import { GuruService } from './guru.service';

@Module({
  imports: [AuthModule],
  controllers: [GuruController],
  providers: [GuruService],
})
export class GuruModule {}
