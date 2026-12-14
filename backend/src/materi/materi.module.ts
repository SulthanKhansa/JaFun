import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { MateriController } from './materi.controller';
import { MateriService } from './materi.service';

@Module({
  imports: [AuthModule],
  controllers: [MateriController],
  providers: [MateriService],
  exports: [MateriService],
})
export class MateriModule {}
