import 'package:flutter/material.dart';

class LangScope extends InheritedNotifier<ValueNotifier<String>> {
  const LangScope({super.key, required super.notifier, required super.child});

  static ValueNotifier<String> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangScope>()!.notifier!;
}

/// Order of values: English, Bangla, Hindi.
const Map<String, List<String>> _text = {
  'welcome': ['Welcome to AstroHavan', 'AstroHavan-এ স্বাগতম', 'AstroHavan में आपका स्वागत है'],
  'mobile': ['Mobile number', 'মোবাইল নম্বর', 'मोबाइल नंबर'],
  'mobileError': ['Enter a 10 digit number', '১০ সংখ্যার নম্বর দিন', '10 अंकों का नंबर डालें'],
  'login': ['Log in', 'লগ ইন', 'लॉग इन'],
  'register': ['Create account', 'নতুন অ্যাকাউন্ট', 'नया खाता'],
  'user': ['User', 'ইউজার', 'यूज़र'],
  'consultant': ['Consultant', 'বিশেষজ্ঞ', 'विशेषज्ञ'],
  'name': ['Name', 'নাম', 'नाम'],
  'required': ['This is required', 'এটি পূরণ করুন', 'यह ज़रूरी है'],
  'speciality': ['Speciality', 'বিষয়', 'विषय'],
  'experience': ['Experience (years)', 'অভিজ্ঞতা (বছর)', 'अनुभव (वर्ष)'],
  'fee': ['Fee per minute (₹), editable later', 'প্রতি মিনিট ফি (₹), পরে বদলানো যাবে', 'प्रति मिनट फीस (₹), बाद में बदल सकते हैं'],
  'submit': ['Submit', 'জমা দিন', 'जमा करें'],
  'pending': ['Sent for verification. Your profile goes live after admin approval.', 'যাচাইয়ের জন্য পাঠানো হয়েছে। অ্যাডমিন অনুমোদনের পর প্রোফাইল চালু হবে।', 'जाँच के लिए भेजा गया। एडमिन की मंज़ूरी के बाद प्रोफ़ाइल चालू होगी।'],
  'email': ['Email', 'ইমেইল', 'ईमेल'],
  'code': ['6 digit code from email', 'ইমেইলে আসা ৬ সংখ্যার কোড', 'ईमेल में आया 6 अंकों का कोड'],
  'password': ['Password (min 6 characters)', 'পাসওয়ার্ড (কমপক্ষে ৬ অক্ষর)', 'पासवर्ड (कम से कम 6 अक्षर)'],
  'weak_password': ['Password must be 6 to 100 characters', 'পাসওয়ার্ড ৬ থেকে ১০০ অক্ষরের হতে হবে', 'पासवर्ड 6 से 100 अक्षर का होना चाहिए'],
  'no_password': ['This account has no password. Use "Log in with email code" below, or create a new account.', 'এই অ্যাকাউন্টে পাসওয়ার্ড নেই। নিচে "ইমেইল কোড দিয়ে লগ ইন" ব্যবহার করুন, বা নতুন অ্যাকাউন্ট খুলুন।', 'इस खाते में पासवर्ड नहीं है। नीचे "ईमेल कोड से लॉग इन" इस्तेमाल करें, या नया खाता बनाएँ।'],
  'server_error': ['Server problem', 'সার্ভারে সমস্যা', 'सर्वर में समस्या'],
  'wrong_login': ['Wrong email or password', 'ইমেইল বা পাসওয়ার্ড ভুল', 'ईमेल या पासवर्ड गलत है'],
  'password_login_off': ['Password login is switched off on the server', 'সার্ভারে পাসওয়ার্ড লগ ইন বন্ধ আছে', 'सर्वर पर पासवर्ड लॉग इन बंद है'],
  'useOtp': ['Log in with email code instead', 'ইমেইল কোড দিয়ে লগ ইন করুন', 'ईमेल कोड से लॉग इन करें'],
  'usePassword': ['Log in with password instead', 'পাসওয়ার্ড দিয়ে লগ ইন করুন', 'पासवर्ड से लॉग इन करें'],
  'sendOtp': ['Send OTP', 'OTP পাঠান', 'OTP भेजें'],
  'changeEmail': ['Change email / resend', 'ইমেইল বদলান / আবার পাঠান', 'ईमेल बदलें / दोबारा भेजें'],
  'invalid_email': ['Enter a valid email', 'সঠিক ইমেইল দিন', 'सही ईमेल डालें'],
  'invalid_code': ['Wrong code', 'ভুল কোড', 'गलत कोड'],
  'code_expired': ['Code expired. Send a new one.', 'কোডের মেয়াদ শেষ। নতুন কোড নিন।', 'कोड की अवधि खत्म। नया कोड लें।'],
  'too_many_requests': ['Please wait and try again', 'একটু পরে আবার চেষ্টা করুন', 'थोड़ी देर बाद कोशिश करें'],
  'mail_failed': ['Could not send email', 'ইমেইল পাঠানো গেল না', 'ईमेल नहीं भेजा जा सका'],
  'verify_email_again': ['Please verify your email again', 'আবার ইমেইল যাচাই করুন', 'ईमेल दोबारा सत्यापित करें'],
  'already_registered': ['Already registered. Please log in.', 'আগেই রেজিস্টার করা আছে। লগ ইন করুন।', 'पहले से पंजीकृत है। लॉग इन करें।'],
  'invalid_details': ['Check the details', 'তথ্যগুলো ঠিক আছে কি দেখুন', 'जानकारी जाँचें'],
  'bad_request': ['Something went wrong', 'কিছু ভুল হয়েছে', 'कुछ गलत हुआ'],
  'network': ['Cannot reach the server', 'সার্ভারের সাথে যোগাযোগ হচ্ছে না', 'सर्वर से संपर्क नहीं हो रहा'],
  'retry': ['Retry', 'আবার চেষ্টা করুন', 'दोबारा कोशिश करें'],
  'book': ['Book', 'বুক করুন', 'बुक करें'],
  'booked': ['Request sent', 'অনুরোধ পাঠানো হয়েছে', 'अनुरोध भेज दिया गया'],
  'pastTime': ['Choose a future time', 'সামনের কোনও সময় বাছুন', 'आगे का समय चुनें'],
  'bookings': ['Bookings', 'বুকিং', 'बुकिंग'],
  'noBookings': ['No bookings yet', 'এখনও কোনও বুকিং নেই', 'अभी कोई बुकिंग नहीं'],
  'requested': ['Waiting', 'অপেক্ষায়', 'प्रतीक्षा में'],
  'accepted': ['Accepted', 'গৃহীত', 'स्वीकृत'],
  'declined': ['Declined', 'বাতিল', 'अस्वीकृत'],
  'approved': ['Profile approved', 'প্রোফাইল অনুমোদিত', 'प्रोफ़ाइल स्वीकृत'],
  'rejected': ['Profile rejected', 'প্রোফাইল বাতিল', 'प्रोफ़ाइल अस्वीकृत'],
  'accept': ['Accept', 'গ্রহণ করুন', 'स्वीकार करें'],
  'decline': ['Decline', 'না করুন', 'अस्वीकार करें'],
  'profile': ['Profile', 'প্রোফাইল', 'प्रोफ़ाइल'],
  'logout': ['Log out', 'লগ আউট', 'लॉग आउट'],
  'lifePath': ['Life path number', 'জীবনপথ সংখ্যা', 'जीवन पथ अंक'],
  'pickBirth': ['Choose birth date', 'জন্মতারিখ বাছুন', 'जन्म तारीख चुनें'],
  'login_required': ['Please log in again', 'আবার লগ ইন করুন', 'दोबारा लॉग इन करें'],
  'connecting': ['Connecting…', 'সংযোগ হচ্ছে…', 'कनेक्ट हो रहा है…'],
  'waiting': ['Waiting for the other person…', 'অন্য জনের অপেক্ষা…', 'दूसरे व्यक्ति का इंतज़ार…'],
  'connected': ['Connected', 'সংযুক্ত', 'कनेक्ट हो गया'],
  'callEnded': ['Call ended', 'কল শেষ', 'कॉल समाप्त'],
  'callFailed': ['Call could not connect', 'কল সংযোগ হল না', 'कॉल कनेक्ट नहीं हुई'],
  'micNeeded': ['Allow the microphone to talk', 'কথা বলতে মাইক্রোফোনের অনুমতি দিন', 'बात करने के लिए माइक की अनुमति दें'],
  'call_not_allowed': ['This call is not allowed', 'এই কলের অনুমতি নেই', 'इस कॉल की अनुमति नहीं है'],
  'call_not_open': ['Call opens 10 minutes before the booked time, for 1 hour after it', 'বুক করা সময়ের ১০ মিনিট আগে থেকে ১ ঘণ্টা পর পর্যন্ত কল করা যায়', 'बुक समय से 10 मिनट पहले से 1 घंटे बाद तक कॉल हो सकती है'],
  'mute': ['Mute', 'মিউট', 'म्यूट'],
  'endCall': ['End', 'শেষ', 'समाप्त'],
  'speaker': ['Speaker', 'স্পিকার', 'स्पीकर'],
  'birthTime': ['Choose birth time', 'জন্মসময় বাছুন', 'जन्म समय चुनें'],
  'birthPlace': ['Birth place (type in English)', 'জন্মস্থান (ইংরেজিতে লিখুন)', 'जन्म स्थान (अंग्रेज़ी में लिखें)'],
  'noPlace': ['Not found. Try the nearest town.', 'পাওয়া যায়নি। কাছের শহরের নাম দিন।', 'नहीं मिला। पास के शहर का नाम डालें।'],
  'createKundli': ['View horoscope', 'কোষ্ঠী দেখুন', 'कुंडली देखें'],
  'lagna': ['Ascendant', 'লগ্ন', 'लग्न'],
  'rashi': ['Moon sign', 'রাশি', 'राशि'],
  'nakshatra': ['Nakshatra', 'নক্ষত্র', 'नक्षत्र'],
  'house': ['House', 'ভাব', 'भाव'],
  'dasha': ['Vimshottari Dasha', 'বিংশোত্তরী দশা', 'विंशोत्तरी दशा'],
  'manglikYes': ['Manglik: Yes (Mars in house 1, 4, 7, 8 or 12)', 'মাঙ্গলিক: হ্যাঁ (মঙ্গল ১, ৪, ৭, ৮ বা ১২ ভাবে)', 'मांगलिक: हाँ (मंगल 1, 4, 7, 8 या 12 भाव में)'],
  'manglikNo': ['Manglik: No', 'মাঙ্গলিক: না', 'मांगलिक: नहीं'],
  'askAstrologer': ['Get it read by an astrologer', 'জ্যোতিষীর কাছে বিচার করান', 'ज्योतिषी से पढ़वाएँ'],
  'today': ["Today's Horoscope", 'আজকের রাশিফল', 'आज का राशिफल'],
  'todaySub': ['Enter your birth date to see your day.', 'জন্মতারিখ দিয়ে আজকের দিন দেখুন।', 'जन्म तारीख डालकर आज का दिन देखें।'],
  'services': ['Services', 'পরিষেবা', 'सेवाएँ'],
  'horoscope': ['Horoscope', 'কোষ্ঠী', 'कुंडली'],
  'marriage': ['Marriage', 'বিবাহ', 'विवाह'],
  'business': ['Business', 'ব্যবসা', 'व्यापार'],
  'shatru': ['Shatru Vinash', 'শত্রু বিনাশ', 'शत्रु विनाश'],
  'palmistry': ['Palmistry', 'হস্তরেখা', 'हस्तरेखा'],
  'numerology': ['Numerology', 'সংখ্যাতত্ত্ব', 'अंक ज्योतिष'],
  'vastu': ['Vastu', 'বাস্তু', 'वास्तु'],
  'tantra': ['Tantra', 'তন্ত্র', 'तंत्र'],
  'career': ['Career', 'কেরিয়ার', 'करियर'],
  'consult': ['What do you need help with?', 'কোন বিষয়ে পরামর্শ চান?', 'किस विषय पर सलाह चाहिए?'],
  'experts': ['Experts', 'বিশেষজ্ঞ', 'विशेषज्ञ'],
  'noExperts': ['No experts here yet', 'এখনও কোনও বিশেষজ্ঞ নেই', 'अभी कोई विशेषज्ञ नहीं है'],
  'call': ['Call', 'কল', 'कॉल'],
  'soon': ['Coming in the next step', 'পরের ধাপে আসছে', 'अगले चरण में आएगा'],
  'home': ['Home', 'হোম', 'होम'],
  'consultNav': ['Consult', 'পরামর্শ', 'परामर्श'],
};

String tr(BuildContext context, String key) {
  final index = const {'en': 0, 'bn': 1, 'hi': 2}[LangScope.of(context).value] ?? 0;
  final list = _text[key];
  if (list != null) return list[index];
  // Unknown server reply such as server_502: show a readable text and the number.
  if (key.startsWith('server_')) {
    return '${_text['server_error']![index]} (${key.substring(7)})';
  }
  return key;
}
