
CREATE  VIEW rt.xrf_clm_reason_cds
AS            
----------------------------------------------------------------------------  
-- 03/27/2018	Robert Mc Gonigle  Initial creation.
----------------------------------------------------------------------------
            
 SELECT clm_reason_cd, desc_txt, status_flg, touch_id, touch_dt FROM AW_SRC.tirs.xrf_clm_reason_cds



