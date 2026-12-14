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
; Tests for the lat/lon contours of aurorax_ccd_contour(), using a small made up
; skymap. No real skymap and no data files are needed.

pro aurorax_test_ccd_contour
  compile_opt idl2

  ; a 20x20 pixel skymap with a circular field of view, 0.1 degrees of latitude
  ; and 0.2 degrees of longitude per pixel, the same at every altitude
  n = 21
  lats = rebin(reform(60.0 + 0.1 * findgen(n), 1, n), n, n)
  lons = rebin(-100.0 + 0.2 * findgen(n), n, n)
  outside = where(sqrt((rebin(findgen(n), n, n) - 10) ^ 2 + (rebin(reform(findgen(n), 1, n), n, n) - 10) ^ 2) gt 8)
  lats[outside] = !values.f_nan
  lons[outside] = !values.f_nan
  skymap = { $
    full_elevation: fltarr(n - 1, n - 1), $
    full_azimuth: fltarr(n - 1, n - 1), $
    full_map_altitude: [90000.0, 110000.0, 150000.0], $
    full_map_latitude: [[[lats]], [[lats]], [[lats]]], $
    full_map_longitude: [[[lons]], [[lons]], [[lons]]]}

  ; one point in the middle of the field of view, and one in the corner of the
  ; skymap's lat/lon range, where the field of view does not reach
  inside_lat = 61.0
  inside_lon = -98.0
  corner_lat = 60.3
  corner_lon = -99.5

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- points inside the field of view'
  ; -----------------------------------------------------------
  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat], contour_lons = [inside_lon], altitude_km = 110)
  atest_n_elements, ccd, 2, 'one point in gives one x and one y'
  atest_equal, ccd[0, 0], 9, 'the point in the middle lands on the middle column'

  ; -----------------------------------------------------------
  atest_suite, 'ccd contour -- points outside the field of view'
  ; -----------------------------------------------------------
  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat, corner_lat], contour_lons = [inside_lon, corner_lon], altitude_km = 110)
  atest_n_elements, ccd, 2, 'a point outside the field of view is removed'
  atest_equal, ccd[0, 0], 9, 'the point inside is kept'

  ccd = aurorax_ccd_contour(skymap, contour_lats = [inside_lat, corner_lat], contour_lons = [inside_lon, corner_lon], altitude_km = 110, /keep_edge_cases)
  atest_n_elements, ccd, 4, 'keep_edge_cases keeps the point outside the field of view'

  atest_note, 'the next call prints a "could not obtain any CCD coordinates" error -- that output is expected'
  atest_null, aurorax_ccd_contour(skymap, contour_lats = [corner_lat], contour_lons = [corner_lon], altitude_km = 110), 'a contour with no points in the field of view returns !null'
end
