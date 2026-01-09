import { Resend } from 'resend';

if (!process.env.RESEND_API_KEY) {
  throw new Error('RESEND_API_KEY is missing. Check your .env file');
}

const resend = new Resend(process.env.RESEND_API_KEY);

export const sendVerificationEmail = async (email, token) => {
  // const link = `${process.env.FRONTEND_URL}/#/verify-email?token=${token}`;
  const link = `https://03941784be5c.ngrok-free.app/users/verify-email?token=${token}`;



  await resend.emails.send({
    from: 'noreply@mychat-test.site',
    to: email,
    subject: 'Verify your email',
    html: `
      <h2>Email Verification</h2>
      <p>Click the link below to verify your email:</p>
      <a href="${link}">${link}</a>
    `,
  });
};



export const sendResetPasswordEmail = async (email, link) => {
  await resend.emails.send({
    from: 'noreply@mychat-test.site',
    to: email,
    subject: 'Reset your password',
    html: `
      <h2>Password Reset</h2>
      <p>Click the link below to reset your password:</p>
      <a href="${link}">${link}</a>
      <p>This link expires in 15 minutes.</p>
    `,
  });
};