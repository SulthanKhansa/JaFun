import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { FlashcardModule } from '../flashcard/flashcard.module';
import { MateriModule } from '../materi/materi.module';
import { AdminController } from './admin.controller';
import { AdminService } from './admin.service';

@Module({
  imports: [AuthModule, FlashcardModule, MateriModule],
  controllers: [AdminController],
  providers: [AdminService],
})
export class AdminModule {}
