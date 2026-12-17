import 'package:flutter/material.dart';
import 'l10n.dart';

/// Order of values: English, Bangla, Hindi.
const signNames = <List<String>>[
  ['Aries', 'মেষ', 'मेष'],
  ['Taurus', 'বৃষ', 'वृषभ'],
  ['Gemini', 'মিথুন', 'मिथुन'],
  ['Cancer', 'কর্কট', 'कर्क'],
  ['Leo', 'সিংহ', 'सिंह'],
  ['Virgo', 'কন্যা', 'कन्या'],
  ['Libra', 'তুলা', 'तुला'],
  ['Scorpio', 'বৃশ্চিক', 'वृश्चिक'],
  ['Sagittarius', 'ধনু', 'धनु'],
  ['Capricorn', 'মকর', 'मकर'],
  ['Aquarius', 'কুম্ভ', 'कुंभ'],
  ['Pisces', 'মীন', 'मीन'],
];
const nakshatraNames = <List<String>>[
  ['Ashwini', 'অশ্বিনী', 'अश्विनी'],
  ['Bharani', 'ভরণী', 'भरणी'],
  ['Krittika', 'কৃত্তিকা', 'कृत्तिका'],
  ['Rohini', 'রোহিণী', 'रोहिणी'],
  ['Mrigashira', 'মৃগশিরা', 'मृगशिरा'],
  ['Ardra', 'আর্দ্রা', 'आर्द्रा'],
  ['Punarvasu', 'পুনর্বসু', 'पुनर्वसु'],
  ['Pushya', 'পুষ্যা', 'पुष्य'],
  ['Ashlesha', 'অশ্লেষা', 'आश्लेषा'],
  ['Magha', 'মঘা', 'मघा'],
  ['Purva Phalguni', 'পূর্ব ফাল্গুনী', 'पूर्वा फाल्गुनी'],
  ['Uttara Phalguni', 'উত্তর ফাল্গুনী', 'उत्तरा फाल्गुनी'],
  ['Hasta', 'হস্তা', 'हस्त'],
  ['Chitra', 'চিত্রা', 'चित्रा'],
  ['Swati', 'স্বাতী', 'स्वाति'],
  ['Vishakha', 'বিশাখা', 'विशाखा'],
  ['Anuradha', 'অনুরাধা', 'अनुराधा'],
  ['Jyeshtha', 'জ্যেষ্ঠা', 'ज्येष्ठा'],
  ['Mula', 'মূলা', 'मूल'],
  ['Purva Ashadha', 'পূর্বাষাঢ়া', 'पूर्वाषाढ़ा'],
  ['Uttara Ashadha', 'উত্তরাষাঢ়া', 'उत्तराषाढ़ा'],
  ['Shravana', 'শ্রবণা', 'श्रवण'],
  ['Dhanishta', 'ধনিষ্ঠা', 'धनिष्ठा'],
  ['Shatabhisha', 'শতভিষা', 'शतभिषा'],
  ['Purva Bhadrapada', 'পূর্ব ভাদ্রপদ', 'पूर्वा भाद्रपद'],
  ['Uttara Bhadrapada', 'উত্তর ভাদ্রপদ', 'उत्तरा भाद्रपद'],
  ['Revati', 'রেবতী', 'रेवती'],
];
const planetNames = <String, List<String>>{
  'Sun': ['Sun', 'রবি', 'सूर्य'],
  'Moon': ['Moon', 'চন্দ্র', 'चंद्र'],
  'Mars': ['Mars', 'মঙ্গল', 'मंगल'],
  'Mercury': ['Mercury', 'বুধ', 'बुध'],
  'Jupiter': ['Jupiter', 'বৃহস্পতি', 'गुरु'],
  'Venus': ['Venus', 'শুক্র', 'शुक्र'],
  'Saturn': ['Saturn', 'শনি', 'शनि'],
  'Rahu': ['Rahu', 'রাহু', 'राहु'],
  'Ketu': ['Ketu', 'কেতু', 'केतु'],
};
const planetShort = <String, String>{
  'Sun': 'Su',
  'Moon': 'Mo',
  'Mars': 'Ma',
  'Mercury': 'Me',
  'Jupiter': 'Ju',
  'Venus': 'Ve',
  'Saturn': 'Sa',
  'Rahu': 'Ra',
  'Ketu': 'Ke',
};

String pick(BuildContext context, List<String> names) =>
    names[const {'en': 0, 'bn': 1, 'hi': 2}[LangScope.of(context).value] ?? 0];
