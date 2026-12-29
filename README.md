# open-os-m12

مشروع تجريبي لبناء نظام مفتوح المصدر بروح iOS لهاتف Samsung Galaxy M12،
باسم وهوية وتصميم أصليين. لا يحتوي هذا المستودع على أي أصول أو علامات
من Apple أو Samsung، ولا على ملفات بائع Samsung؛ تلك الملفات تُجلب وقت
البناء من مصادرها الأصلية ولا تُعاد إعادة توزيعها هنا.

An experimental project to build an open-source, iOS-inspired system for
the Samsung Galaxy M12, with an original name, identity and design. This
repository contains no Apple or Samsung assets or trademarks, and no
Samsung vendor blobs; those are fetched at build time from their original
sources and are not redistributed here.

## الحالة / Status

- المرحلة الحالية: تجربة بناء سحابية مجانية لروم LineageOS 21 غير المعدّل
  على GitHub Actions، لقياس إمكانية البناء فعلياً. لا تفليش ولا نشر إصدار.
- Current phase: a free cloud-build trial of the unmodified LineageOS 21
  ROM on GitHub Actions, to measure whether building is feasible at all.
  No flashing, no release publishing.
- الروم الأساسي مجرّب من مطوّره على SM-M127G فقط؛ دعم SM-M127F غير مختبر.
- The base ROM was tested by its developer on the SM-M127G only;
  SM-M127F support is untested.

## الخطة / Plan

1. إثبات طريق البناء السحابي المجاني للروم غير المعدّل.
2. تعديل النظام بروح iOS: SystemUI، الإعدادات، المشغّل، الحركات، بهوية أصلية.
3. دمج touchHLE كتطبيق اختياري لتشغيل بعض ألعاب iPhone القديمة
   المتوافقة (2008–2011) بملفات IPA قانونية يملكها المستخدم.
   لا دعم لتطبيقات iOS الحديثة.
4. اختبار الجهاز قرار منفصل عالي المخاطر، بعد نسخة احتياطية وموافقة صريحة.

1. Prove the free cloud build route with the unmodified ROM.
2. Reshape the system with an iOS spirit: SystemUI, Settings, launcher,
   gestures — with an original identity.
3. Integrate touchHLE as an optional app for some compatible early
   iPhone games (2008–2011) using legally owned IPA files.
   No support for modern iOS apps.
4. Device testing is a separate high-risk decision, after a full backup
   and explicit approval.

## البناء / Build

شغّل workflow «Build LineageOS 21 for Galaxy M12 (trial)» يدوياً من تبويب
Actions، أو ادفع تغييراً على ملفات البناء. انظر `docs/SOURCES.md`
للمصادر والحدود.

Run the "Build LineageOS 21 for Galaxy M12 (trial)" workflow manually
from the Actions tab, or push a change to the build files. See
`docs/SOURCES.md` for sources and limits.
