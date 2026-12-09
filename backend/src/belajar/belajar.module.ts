import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { BadgesModule } from '../badges/badges.module';
import { BelajarController } from './belajar.controller';
import { BelajarService } from './belajar.service';

@Module({
  imports: [AuthModule, BadgesModule],
  controllers: [BelajarController],
  providers: [BelajarService],
})
export class BelajarModule {}
