
--SELECT * FROM [kalido].[att_fnl_dsp]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_fnl_dsp] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_fnl_dsp]
AS

--TIRS
SELECT
       FNL_DSP_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,FNL_DSP_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.claimFinalDisposition


