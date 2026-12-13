import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { AdminModule } from './admin/admin.module';
import { AuthModule } from './auth/auth.module';
import { BadgesModule } from './badges/badges.module';
import { BelajarModule } from './belajar/belajar.module';
import { ChatbotModule } from './chatbot/chatbot.module';
import { GameModule } from './game/game.module';
import { GuruModule } from './guru/guru.module';
import { HealthModule } from './health/health.module';
import { PeringkatModule } from './peringkat/peringkat.module';
import { PrismaModule } from './prisma/prisma.module';
import { SiswaModule } from './siswa/siswa.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    HealthModule,
    AuthModule,
    AdminModule,
    BadgesModule,
    SiswaModule,
    BelajarModule,
    GameModule,
    PeringkatModule,
    GuruModule,
    ChatbotModule,
  ],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}
