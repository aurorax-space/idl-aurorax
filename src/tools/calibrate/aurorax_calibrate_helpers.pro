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

function __aurorax_perform_dark_frame_calibration, images, size
  ; This method will perform a dark frame correction by subtracting an average
  ; of a bottom corner grid from the image (ie. 4x4.).

  ; NOTE: This is an internal-only used function. It is not publicly exposed.
  compile_opt hidden, idl2

  ; Add dimension if it's a single frame
  if n_elements(size(images, /dimensions)) eq 2 then begin
    images = reform(images, (size(images, /dimensions))[0], (size(images, /dimensions))[1], 1)
  endif

  ; Number of frames to process
  ;
  ; NOTE: this has to be captured here, before the long() conversion below.
  ; IDL drops a trailing length-1 dimension, so for a single frame the
  ; converted array is 2D again -- re-deriving the frame count from it would
  ; pick up the row count instead and run the loop off the end of the array.
  n_frames = (size(images, /dimensions))[-1]

  ; Extract NxN box from lower left corner, compute means
  dark_means = long(total(total(images[0 : size - 1, 0 : size - 1, *], 1, /double), 1) / (size * size))

  ; apply
  ;
  ; NOTE: we convert to int32 to avoid lower-bound rollover and allow
  ; for negative numbers.
  ;

  new_images = long(images)
  for i = 0, n_frames - 1 do begin
    new_images[*, *, i] = new_images[*, *, i] - dark_means[i]
  endfor

  ; If image was single frame to start, remove extra axis
  return, reform(new_images)
end

function __aurorax_perform_dark_template_calibration, images, cal_dark_template, box_size
  ; This method will perform a dark frame correction by subtracting a dark
  ; template from each image, along with the offset between the image and the
  ; template. The offset is the mean of the medians of the four corner boxes
  ; of the image (ie. 16x16) minus the same of the template.

  ; NOTE: This is an internal-only used function. It is not publicly exposed.
  compile_opt hidden, idl2

  ; Add dimension if it's a single frame
  if n_elements(size(images, /dimensions)) eq 2 then begin
    images = reform(images, (size(images, /dimensions))[0], (size(images, /dimensions))[1], 1)
  endif

  ; Number of frames to process
  n_frames = (size(images, /dimensions))[-1]

  ; convert types to maintain precision
  new_images = float(images)
  dark_template = float(cal_dark_template.dark_template)

  ; compute the corner level of the template
  template_level = mean([ $
    median(dark_template[0 : box_size - 1, 0 : box_size - 1], /even), $
    median(dark_template[0 : box_size - 1, -box_size : *], /even), $
    median(dark_template[-box_size : *, 0 : box_size - 1], /even), $
    median(dark_template[-box_size : *, -box_size : *], /even)])

  ; for each image, subtract the template and the offset
  for i = 0, n_frames - 1 do begin
    image_level = mean([ $
      median(new_images[0 : box_size - 1, 0 : box_size - 1, i], /even), $
      median(new_images[0 : box_size - 1, -box_size : *, i], /even), $
      median(new_images[-box_size : *, 0 : box_size - 1, i], /even), $
      median(new_images[-box_size : *, -box_size : *, i], /even)])
    new_images[*, *, i] = new_images[*, *, i] - dark_template - (image_level - template_level)
  endfor

  ; If image was single frame to start, remove extra axis
  return, reform(new_images)
end

function __aurorax_perform_flatfield_calibration, images, cal_flatfield
  ; Performs flatfield calibration using a calibration file
  ;
  ; NOTE: This is an internal-only used function. It is not publicly exposed.
  compile_opt hidden

  ; Add dimension if it's a single frame
  if n_elements(size(images, /dimensions)) eq 2 then begin
    images = reform(images, (size(images, /dimensions))[0], (size(images, /dimensions))[1], 1)
  endif

  ; for each image, apply multiplier
  for i = 0, (size(images, /dimensions))[-1] - 1 do begin
    images[*, *, i] = images[*, *, i] * cal_flatfield.flat_field_multiplier
  endfor

  ; remove single frame axis if one was added
  return, reform(images)
end

function __aurorax_perform_rayleighs_calibration, images, cal_rayleighs, exposure_length_sec
  ; Performs rayleighs calibration using a calibration file
  ;
  ; NOTE: This is an internal-only used function. It is not publicly exposed.
  compile_opt hidden

  ; Add dimension if it's a single frame
  if n_elements(size(images, /dimensions)) eq 2 then begin
    images = reform(images, (size(images, /dimensions))[0], (size(images, /dimensions))[1], 1)
  endif

  ; convert types to maintain precision
  images = float(images)
  exposure_length_sec = float(exposure_length_sec)

  ; apply rayleighs conversion
  images = (images * cal_rayleighs.rayleighs_perdn_persecond) / exposure_length_sec

  ; remove single frame axis if one was added
  return, reform(images)
end
