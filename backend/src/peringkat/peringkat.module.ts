import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { PeringkatController } from './peringkat.controller';
import { PeringkatService } from './peringkat.service';

@Module({
  imports: [AuthModule],
  controllers: [PeringkatController],
  providers: [PeringkatService],
})
export class PeringkatModule {}
