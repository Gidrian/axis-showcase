# Trace cleaner example

A filter over a short, fictional location trace. It drops non-positive accuracy, accuracy worse than 30 metres, points that fall inside a half-open pause, and points that would require more than 45 metres per second from the last point kept. Distance is a haversine over the points that remain.

These cutoffs are not the Axis recorder's. Axis asks the platform for best accuracy and a 3 metre distance filter, then applies its own filtering in the ride services. This package does not import that code and does not contain a real route.

## Run

```bash
dart test
```

No credentials and no Flutter install are required.
