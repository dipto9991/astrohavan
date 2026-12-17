const nodemailer = require('nodemailer');
const { required } = require('./config');

// SMTP is only needed for the email-code login. The server starts without it,
// and password login works. Sending a code without SMTP settings fails with mail_failed.
function createMailer() {
  let transport;
  let from;
  return (email, code) => {
    if (!transport) {
      const port = Number(process.env.SMTP_PORT || 465);
      transport = nodemailer.createTransport({
        host: required('SMTP_HOST'),
        port,
        secure: port === 465,
        requireTLS: port !== 465,
        auth: { user: required('SMTP_USER'), pass: required('SMTP_PASSWORD') },
      });
      from = required('MAIL_FROM');
    }
    return transport.sendMail({
      from,
      to: email,
      subject: 'Your AstroHavan login code',
      text: `Your AstroHavan code is ${code}. It is valid for 10 minutes. Do not share it with anyone.`,
    });
  };
}

module.exports = { createMailer };
