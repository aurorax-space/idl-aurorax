; -------------------------------------------------------------
; Copyright 2024 University of Calgary
;
; Licensed under the Apache License, Version 2.0 (the "License");
; you may not use this file except in compliance with the License.
; You may obtain a copy of the License at
;
; http://www.apache.org/licenses/LICENSE-2.0
;
; Unless required by applicable law or agreed to in writing, software
; distributed under the License is distributed on an "AS IS" BASIS,
; WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
; See the License for the specific language governing permissions and
; limitations under the License.
; -------------------------------------------------------------
;
; Tests for how aurorax_mosaic_prep_images() lines up sites with missing frames, using
; small made up images.

;+
; Build 4x4 pixel images, with every pixel set to the seconds of its timestamp.
;-
function __atest_mosaic_images, site_uid, timestamps
  compile_opt idl2

  n_frames = n_elements(timestamps)
  images = uintarr(4, 4, n_frames)
  for i = 0, n_frames - 1 do images[*, *, i] = fix(strmid(timestamps[i], 17, 2))
  return, {data: images, timestamp: list(timestamps, /extract), metadata: list({site_uid: site_uid}), dataset: {name: 'THEMIS_ASI_RAW'}}
end

pro aurorax_test_mosaic_prep_images
  compile_opt idl2

  full = __atest_mosaic_images('gill', '2024-05-11 06:54:' + ['00', '03', '06', '09'] + '.110381 utc')
  dropped = __atest_mosaic_images('rabb', '2024-05-11 06:54:' + ['00', '03', '09'] + '.003418 utc')
  single = __atest_mosaic_images('fsmi', '2024-05-11 06:54:09.387420 utc')

  ; -----------------------------------------------------------
  atest_suite, 'mosaic prep images -- sites with missing frames'
  ; -----------------------------------------------------------
  prepped = aurorax_mosaic_prep_images(list(full, dropped))
  atest_equal, prepped['timestamps'], '2024-05-11 06:54:' + ['00', '03', '06', '09'], 'every timestamp is included'
  atest_equal, reform(((prepped['images'])['gill'])[0, 0, *]), [0, 3, 6, 9], 'frames are placed at their timestamps'
  values = reform(((prepped['images'])['rabb'])[0, 0, *])
  atest_equal, finite(values), [1, 1, 0, 1], 'a dropped frame is filled with nans'
  atest_equal, values[[0, 1, 3]], [0, 3, 9], 'frames around a dropped frame are placed at their timestamps'

  foreach images, list(list(full, single), list(single, full)), i do begin
    desc = ' (listed ' + (['last', 'first'])[i] + ')'
    prepped = aurorax_mosaic_prep_images(images)
    atest_n_elements, prepped['timestamps'], 4, 'every timestamp is included with a site that has one frame' + desc
    values = reform(((prepped['images'])['fsmi'])[0, 0, *])
    atest_equal, finite(values), [0, 0, 0, 1], 'a site with one frame is placed at its timestamp' + desc
  endforeach

  ; spectrograph data has an array of timestamps instead of a list
  spect = {data: {spectra: fltarr(8, 60, 3) + 1.0}, timestamp: '2024-05-11 06:54:' + ['00', '03', '09'] + '.000000 utc', $
    metadata: {site_uid: 'luck', wavelength: 540.0 + 0.5 * findgen(60)}, dataset: {name: 'TREX_SPECT_PROCESSED_V1'}}
  prepped = aurorax_mosaic_prep_images(list(full, spect))
  values = reform(((prepped['images'])['luck'])[0, *])
  atest_equal, finite(values), [1, 1, 0, 1], 'spectrograph frames are placed at their timestamps'
end
