import sys, json, mediapipe as mp
from mediapipe.tasks.python import vision, BaseOptions
det = vision.FaceLandmarker.create_from_options(vision.FaceLandmarkerOptions(base_options=BaseOptions(model_asset_path='face_landmarker.task'), num_faces=1))
out = {}
for f in sys.argv[1:]:
    im = mp.Image.create_from_file(f)
    r = det.detect(im)
    if not r.face_landmarks: print('NO FACE', f); continue
    out[f] = [[p.x * im.width, p.y * im.height] for p in r.face_landmarks[0][:468]]
    print(f, im.width, im.height, len(r.face_landmarks[0]))
json.dump(out, open('landmarks.json', 'w'))
