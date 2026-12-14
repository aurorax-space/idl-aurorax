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
; Tests for the spectrograph side of aurorax_mosaic_prep_skymap(), using a small
; made up skymap. No real skymap is needed.

pro aurorax_test_mosaic_prep_skymap
  compile_opt idl2

  ; a spectrograph skymap with 6 spatial bins, the first and last ones outside
  ; of the field of view. Bins are 0.4, 0.5 and 0.7 degrees of latitude apart
  ; at 90, 110 and 150 km
  n = 6
  elev = [!values.f_nan, 30.0, 60.0, 90.0, 60.0, !values.f_nan]
  lats_90 = 60.0 + 0.4 * findgen(n)
  lats_110 = 60.0 + 0.5 * findgen(n)
  lats_150 = 60.0 + 0.7 * findgen(n)
  lons = replicate(257.0, n)
  outside = where(~finite(elev))
  lats_90[outside] = !values.f_nan
  lats_110[outside] = !values.f_nan
  lats_150[outside] = !values.f_nan
  lons[outside] = !values.f_nan
  skymap = { $
    site_uid: 'test', $
    project_uid: 'spect', $
    full_elevation: elev, $
    full_map_altitude: [90000.0, 110000.0, 150000.0], $
    full_map_latitude: [[lats_90], [lats_110], [lats_150]], $
    full_map_longitude: [[lons], [lons], [lons]]}

  ; -----------------------------------------------------------
  atest_suite, 'mosaic prep skymap -- spectrograph bins at a skymap altitude'
  ; -----------------------------------------------------------
  prepped = aurorax_mosaic_prep_skymap(list(skymap), 110)
  atest_not_null, prepped, 'a spectrograph skymap gets prepped'
  polyfill_lat = (prepped['polyfill_lat'])[0]
  polyfill_lon = (prepped['polyfill_lon'])[0]
  atest_equal, size(polyfill_lat, /dimensions), [5, n], 'five polygon points for each bin'
  atest_close, polyfill_lat[*, 2], [60.75, 61.25, 61.25, 60.75, 60.75], 0.0001, 'a bin is filled halfway to its neighbours, around its skymap latitude'
  atest_close, polyfill_lon[*, 2], [-103.5, -103.5, -102.5, -102.5, -103.5], 0.0001, 'a bin is filled half the slit width to either side of its skymap longitude'
  atest_close, polyfill_lat[*, 1], [60.25, 60.75, 60.75, 60.25, 60.25], 0.0001, 'the first bin in the field of view is filled around its skymap latitude'
  atest_close, polyfill_lat[*, 4], [61.75, 62.25, 62.25, 61.75, 61.75], 0.0001, 'the last bin in the field of view is filled around its skymap latitude'
  atest_equal, total(abs(polyfill_lat[*, [0, 5]])), 0.0, 'bins outside of the field of view are not filled'

  ; -----------------------------------------------------------
  atest_suite, 'mosaic prep skymap -- spectrograph bins at other altitudes'
  ; -----------------------------------------------------------
  prepped = aurorax_mosaic_prep_skymap(list(skymap), 130)
  polyfill_lat = (prepped['polyfill_lat'])[0]
  atest_close, polyfill_lat[*, 2], [60.9, 61.5, 61.5, 60.9, 60.9], 0.0001, 'an altitude between the skymap altitudes is interpolated'

  prepped = aurorax_mosaic_prep_skymap(list(skymap), 200)
  polyfill_lat = (prepped['polyfill_lat'])[0]
  atest_close, polyfill_lat[*, 2], [61.425, 62.375, 62.375, 61.425, 61.425], 0.0001, 'an altitude above the skymap altitudes is extrapolated'
end
