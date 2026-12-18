import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ThrottlerModule } from '@nestjs/throttler';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { AdminModule } from './admin/admin.module';
import { AuthModule } from './auth/auth.module';
import { BadgesModule } from './badges/badges.module';
import { ChatbotModule } from './chatbot/chatbot.module';
import { FlashcardModule } from './flashcard/flashcard.module';
import { GameModule } from './game/game.module';
import { GuruModule } from './guru/guru.module';
import { HealthModule } from './health/health.module';
import { MateriModule } from './materi/materi.module';
import { PeringkatModule } from './peringkat/peringkat.module';
import { PrismaModule } from './prisma/prisma.module';
import { SiswaModule } from './siswa/siswa.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    ThrottlerModule.forRoot([
      { name: 'default', ttl: 60_000, limit: 10 },
    ]),
    PrismaModule,
    HealthModule,
    AuthModule,
    AdminModule,
    BadgesModule,
    SiswaModule,
    FlashcardModule,
    MateriModule,
    GameModule,
    PeringkatModule,
    GuruModule,
    ChatbotModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
