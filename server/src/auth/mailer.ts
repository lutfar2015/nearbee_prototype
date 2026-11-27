import nodemailer from 'nodemailer';

import type { AppConfig } from '../config.js';

export interface AuthMailer {
  sendVerificationCode(email: string, code: string): Promise<void>;
}

export class SmtpAuthMailer implements AuthMailer {
  private readonly transporter;

  constructor(private readonly config: AppConfig) {
    this.transporter = nodemailer.createTransport(config.SMTP_URL);
  }

  async sendVerificationCode(email: string, code: string): Promise<void> {
    await this.transporter.sendMail({
      from: this.config.MAIL_FROM,
      to: email,
      subject: 'Your NearBee verification code',
      text: `Your NearBee verification code is ${code}. It expires in 10 minutes.`,
    });
  }
}
