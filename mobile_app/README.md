# AquaPure Mobile Apps

The mobile apps are separated into two standalone Flutter Android projects:

```
mobile_app/
├── customer_app/   # AquaPure Customer App (aquapure_customer, com.aquapure.aquapure_mobile)
└── dealer_app/     # AquaPure Dealer App   (aquapure_dealer,   com.aquapure.aquapure_dealer)
```

## Customer App
```bash
cd mobile_app/customer_app
flutter pub get
flutter run
```

## Dealer App
```bash
cd mobile_app/dealer_app
flutter pub get
flutter run
```

Both apps connect to the same Firebase project (`water-purifier-app-6ffed`) and can be installed side-by-side on the same Android device.
