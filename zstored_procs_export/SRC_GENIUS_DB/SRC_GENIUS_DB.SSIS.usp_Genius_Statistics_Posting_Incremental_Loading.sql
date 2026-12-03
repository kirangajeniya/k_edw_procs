-- Database: SRC_GENIUS_DB
-- Schema: SSIS
-- Procedure: usp_Genius_Statistics_Posting_Incremental_Loading




CREATE PROCEDURE [SSIS].[usp_Genius_Statistics_Posting_Incremental_Loading] (@pnETLLoadID INT)
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_Genius_Statistics_Posting_Incremental_Loading


		* Purpose: Loads transactions in table ZSE5DF00_StatisticsPosting based on ZWE9DF00
		* and build date using TSQL-2008 Merge Functionality
				
		11/21/2009 rmotiani
		12/28/12	rmm			proc template
		1/15/13		rmm			added disabling / rebuilding indexes before / after data dump

	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS On 


	DECLARE @vdtStartTime DATETIME
	DECLARE @vdtEndTime DATETIME
	DECLARE @vsCDCDate AS VARCHAR(20)
	DECLARE @vnE5MINB_Max AS DECIMAL(9,0)
	DECLARE @vsSQL AS VARCHAR(4000)

	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	SET @vdtStartTime = GETDATE();

	SELECT @vsCDCDate=CONVERT(VARCHAR,CAST (etlData AS DATE),120) FROM EDW_Staging.._ETLControl where etlKey = 'CDC_Date';



    BEGIN TRY 

        BEGIN TRANSACTION 


		
IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_1')
ALTER INDEX [ix_1] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_3')
ALTER INDEX [ix_3] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_4')
ALTER INDEX [ix_4] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_5')
ALTER INDEX [ix_5] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_6')
ALTER INDEX [ix_6] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_7')
ALTER INDEX [ix_7] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'ix_8')
ALTER INDEX [ix_8] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'IX01_ZSE5DF00')
ALTER INDEX [IX01_ZSE5DF00] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE

IF  EXISTS (SELECT * FROM src_genius_db.sys.indexes WHERE object_id = OBJECT_ID(N'src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting]') AND name = N'IX02_ZSE5DF00')
ALTER INDEX [IX02_ZSE5DF00] ON src_genius_db.[dbo].[ZSE5DF00_StatisticsPosting] DISABLE



IF EXISTS (select * from SRC_GENIUS_DB.dbo.sysobjects where name = 'ZSE5DF00_TEMP')
DROP TABLE SRC_GENIUS_DB.dbo.ZSE5DF00_TEMP;


/***********************************************************************
Get records that have been added or changed since the last build date
***********************************************************************/
SELECT @vsSQL=
'
SELECT
   E5MINB,E5E6CD,E5E0CD,E5MPNB,E5RZST,E5R0ST,E5RXST,E5B300,E5TRRF,E5GPMT,E5E0F8,E5MANU,E5MASE,E5EDNO,E5RKRS,E5SDSQ,E5SFEN,E5CVSQ,E5CVEN,E5N1CD,E5G0PY,E5PRCO,E5D5BX,E5CNCD,E5M1CD,E5M0CD,E5TAJA,E5TAJB,E5GRII,E5DJD1,E5FGTD,E5TAQR,E5TAQS,E5TAQU,E5PGTX,E5TAQV,E5TARK,E5TARL,E5TARN,E5TARM,E5TARC,E5TARA,E5TARB,E5TARH,E5TARE,E5TARG,E5E5AA,E5E5AB,E5N2CD,E5B347,E5E5A7,E5E5A8,E5E5A9,E5TARI,E5E5D1,E5E5D2,E5SIDT,E5SQTX,E5MMNB,E5AKDT,E5OANB,E5NRGU,E5ABDT,E5MNNB,E5R3ST,E5R2ST,E5R9ST,E5SAST,E5DEIS,E5M2CD,E5OICD,E5M4CD,E5M3CD,E5M6CD,E5M5CD,E5M8CD,E5M7CD,E5NBCD,E5M9CD,E5B340,E5NCCD,E5E5F1,E5E5F2,E5E5F3,E5E5F4,E5E5F5,E5E5F6,E5E5F7,E5E5F8,E5BRNC,E5S1NC,E5S2NC,E5OSAC,E5SUD1,E5SUD2,E5SUD3,E5SUD4,E5SUD5,E5SUD6,E5SUC1,E5SUC2,E5SUC3,E5SUC4,E5SUC5,E5SUC6,E5SUS1,E5SUS2,E5SUS3,E5SUS4,E5SUF1,E5SUF2,E5SUF3,E5SUF4,E5SUF5,E5SUF6,E5SUF7,E5SUF8,E5SUF9,E5SUFA,E5SUFB,E5SUFC,E5SUFD,E5SUFE,E5SUFF,E5SUFG,E5SUFH,E5SUFI,E5SUFJ,E5SUFK,e9eddt  
   FROM 
   ZSE5DF00 ZSE5
   INNER JOIN 
   XGAWDTA.ZWE9DF00 ZWE9 
   ON ZSE5.E5TAQV = ZWE9.E9EDFK
   WHERE     ---(ZSE5.E5RZST = ''1'') AND 
			ZWE9.E9EDFN = ''ACCOUNTS''
   AND date(substring(e9eddt,4,2) || ''/'' || substring(e9eddt,6,2) || ''/'' || 20 || substring(e9eddt,2,2)) >=date(''' + @vsCDCDate + ''')
   
   '

SET @vsSQL=  N'SELECT * INTO SRC_GENIUS_DB.dbo.ZSE5DF00_TEMP
			FROM OPENQUERY(Genius,    ''' + REPLACE(@vsSQL, '''', '''''') + ''')'


EXEC (@vsSQL);


/****************************************************************************
USE TSQL MERGE TO UPDATE INSERT SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting
*****************************************************************************/

MERGE INTO SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5
USING SRC_GENIUS_DB.dbo.ZSE5DF00_TEMP TEMP



ON TEMP.E5MINB = ZSE5.E5MINB
WHEN MATCHED THEN 
UPDATE
SET ZSE5.E5E6CD = TEMP.E5E6CD,
ZSE5.E5E0CD = TEMP.E5E0CD,
ZSE5.E5MPNB = TEMP.E5MPNB,
ZSE5.E5RZST = TEMP.E5RZST,
ZSE5.E5R0ST = TEMP.E5R0ST,
ZSE5.E5RXST = TEMP.E5RXST,
ZSE5.E5B300 = TEMP.E5B300,
ZSE5.E5TRRF = TEMP.E5TRRF,
ZSE5.E5GPMT = TEMP.E5GPMT,
ZSE5.E5E0F8 = TEMP.E5E0F8,
ZSE5.E5MANU = TEMP.E5MANU,
ZSE5.E5MASE = TEMP.E5MASE,
ZSE5.E5EDNO = TEMP.E5EDNO,
ZSE5.E5RKRS = TEMP.E5RKRS,
ZSE5.E5SDSQ = TEMP.E5SDSQ,
ZSE5.E5SFEN = TEMP.E5SFEN,
ZSE5.E5CVSQ = TEMP.E5CVSQ,
ZSE5.E5CVEN = TEMP.E5CVEN,
ZSE5.E5N1CD = TEMP.E5N1CD,
ZSE5.E5G0PY = TEMP.E5G0PY,
ZSE5.E5PRCO = TEMP.E5PRCO,
ZSE5.E5D5BX = TEMP.E5D5BX,
ZSE5.E5CNCD = TEMP.E5CNCD,
ZSE5.E5M1CD = TEMP.E5M1CD,
ZSE5.E5M0CD = TEMP.E5M0CD,
ZSE5.E5TAJA = TEMP.E5TAJA,
ZSE5.E5TAJB = TEMP.E5TAJB,
ZSE5.E5GRII = TEMP.E5GRII,
ZSE5.E5DJD1 = TEMP.E5DJD1,
ZSE5.E5FGTD = TEMP.E5FGTD,
ZSE5.E5TAQR = TEMP.E5TAQR,
ZSE5.E5TAQS = TEMP.E5TAQS,
ZSE5.E5TAQU = TEMP.E5TAQU,
ZSE5.E5PGTX = TEMP.E5PGTX,
ZSE5.E5TAQV = TEMP.E5TAQV,
ZSE5.E5TARK = TEMP.E5TARK,
ZSE5.E5TARL = TEMP.E5TARL,
ZSE5.E5TARN = TEMP.E5TARN,
ZSE5.E5TARM = TEMP.E5TARM,
ZSE5.E5TARC = TEMP.E5TARC,
ZSE5.E5TARA = TEMP.E5TARA,
ZSE5.E5TARB = TEMP.E5TARB,
ZSE5.E5TARH = TEMP.E5TARH,
ZSE5.E5TARE = TEMP.E5TARE,
ZSE5.E5TARG = TEMP.E5TARG,
ZSE5.E5E5AA = TEMP.E5E5AA,
ZSE5.E5E5AB = TEMP.E5E5AB,
ZSE5.E5N2CD = TEMP.E5N2CD,
ZSE5.E5B347 = TEMP.E5B347,
ZSE5.E5E5A7 = TEMP.E5E5A7,
ZSE5.E5E5A8 = TEMP.E5E5A8,
ZSE5.E5E5A9 = TEMP.E5E5A9,
ZSE5.E5TARI = TEMP.E5TARI,
ZSE5.E5E5D1 = TEMP.E5E5D1,
ZSE5.E5E5D2 = TEMP.E5E5D2,
ZSE5.E5SIDT = TEMP.E5SIDT,
ZSE5.E5SQTX = TEMP.E5SQTX,
ZSE5.E5MMNB = TEMP.E5MMNB,
ZSE5.E5AKDT = TEMP.E5AKDT,
ZSE5.E5OANB = TEMP.E5OANB,
ZSE5.E5NRGU = TEMP.E5NRGU,
ZSE5.E5ABDT = TEMP.E5ABDT,
ZSE5.E5MNNB = TEMP.E5MNNB,
ZSE5.E5R3ST = TEMP.E5R3ST,
ZSE5.E5R2ST = TEMP.E5R2ST,
ZSE5.E5R9ST = TEMP.E5R9ST,
ZSE5.E5SAST = TEMP.E5SAST,
ZSE5.E5DEIS = TEMP.E5DEIS,
ZSE5.E5M2CD = TEMP.E5M2CD,
ZSE5.E5OICD = TEMP.E5OICD,
ZSE5.E5M4CD = TEMP.E5M4CD,
ZSE5.E5M3CD = TEMP.E5M3CD,
ZSE5.E5M6CD = TEMP.E5M6CD,
ZSE5.E5M5CD = TEMP.E5M5CD,
ZSE5.E5M8CD = TEMP.E5M8CD,
ZSE5.E5M7CD = TEMP.E5M7CD,
ZSE5.E5NBCD = TEMP.E5NBCD,
ZSE5.E5M9CD = TEMP.E5M9CD,
ZSE5.E5B340 = TEMP.E5B340,
ZSE5.E5NCCD = TEMP.E5NCCD,
ZSE5.E5E5F1 = TEMP.E5E5F1,
ZSE5.E5E5F2 = TEMP.E5E5F2,
ZSE5.E5E5F3 = TEMP.E5E5F3,
ZSE5.E5E5F4 = TEMP.E5E5F4,
ZSE5.E5E5F5 = TEMP.E5E5F5,
ZSE5.E5E5F6 = TEMP.E5E5F6,
ZSE5.E5E5F7 = TEMP.E5E5F7,
ZSE5.E5E5F8 = TEMP.E5E5F8,
ZSE5.E5BRNC = TEMP.E5BRNC,
ZSE5.E5S1NC = TEMP.E5S1NC,
ZSE5.E5S2NC = TEMP.E5S2NC,
ZSE5.E5OSAC = TEMP.E5OSAC,
ZSE5.E5SUD1 = TEMP.E5SUD1,
ZSE5.E5SUD2 = TEMP.E5SUD2,
ZSE5.E5SUD3 = TEMP.E5SUD3,
ZSE5.E5SUD4 = TEMP.E5SUD4,
ZSE5.E5SUD5 = TEMP.E5SUD5,
ZSE5.E5SUD6 = TEMP.E5SUD6,
ZSE5.E5SUC1 = TEMP.E5SUC1,
ZSE5.E5SUC2 = TEMP.E5SUC2,
ZSE5.E5SUC3 = TEMP.E5SUC3,
ZSE5.E5SUC4 = TEMP.E5SUC4,
ZSE5.E5SUC5 = TEMP.E5SUC5,
ZSE5.E5SUC6 = TEMP.E5SUC6,
ZSE5.E5SUS1 = TEMP.E5SUS1,
ZSE5.E5SUS2 = TEMP.E5SUS2,
ZSE5.E5SUS3 = TEMP.E5SUS3,
ZSE5.E5SUS4 = TEMP.E5SUS4,
ZSE5.E5SUF1 = TEMP.E5SUF1,
ZSE5.E5SUF2 = TEMP.E5SUF2,
ZSE5.E5SUF3 = TEMP.E5SUF3,
ZSE5.E5SUF4 = TEMP.E5SUF4,
ZSE5.E5SUF5 = TEMP.E5SUF5,
ZSE5.E5SUF6 = TEMP.E5SUF6,
ZSE5.E5SUF7 = TEMP.E5SUF7,
ZSE5.E5SUF8 = TEMP.E5SUF8,
ZSE5.E5SUF9 = TEMP.E5SUF9,
ZSE5.E5SUFA = TEMP.E5SUFA,
ZSE5.E5SUFB = TEMP.E5SUFB,
ZSE5.E5SUFC = TEMP.E5SUFC,
ZSE5.E5SUFD = TEMP.E5SUFD,
ZSE5.E5SUFE = TEMP.E5SUFE,
ZSE5.E5SUFF = TEMP.E5SUFF,
ZSE5.E5SUFG = TEMP.E5SUFG,
ZSE5.E5SUFH = TEMP.E5SUFH,
ZSE5.E5SUFI = TEMP.E5SUFI,
ZSE5.E5SUFJ = TEMP.E5SUFJ,
ZSE5.E5SUFK = TEMP.E5SUFK


WHEN NOT MATCHED THEN 
INSERT 
(

E5MINB,
E5E6CD,
E5E0CD,
E5MPNB,
E5RZST,
E5R0ST,
E5RXST,
E5B300,
E5TRRF,
E5GPMT,
E5E0F8,
E5MANU,
E5MASE,
E5EDNO,
E5RKRS,
E5SDSQ,
E5SFEN,
E5CVSQ,
E5CVEN,
E5N1CD,
E5G0PY,
E5PRCO,
E5D5BX,
E5CNCD,
E5M1CD,
E5M0CD,
E5TAJA,
E5TAJB,
E5GRII,
E5DJD1,
E5FGTD,
E5TAQR,
E5TAQS,
E5TAQU,
E5PGTX,
E5TAQV,
E5TARK,
E5TARL,
E5TARN,
E5TARM,
E5TARC,
E5TARA,
E5TARB,
E5TARH,
E5TARE,
E5TARG,
E5E5AA,
E5E5AB,
E5N2CD,
E5B347,
E5E5A7,
E5E5A8,
E5E5A9,
E5TARI,
E5E5D1,
E5E5D2,
E5SIDT,
E5SQTX,
E5MMNB,
E5AKDT,
E5OANB,
E5NRGU,
E5ABDT,
E5MNNB,
E5R3ST,
E5R2ST,
E5R9ST,
E5SAST,
E5DEIS,
E5M2CD,
E5OICD,
E5M4CD,
E5M3CD,
E5M6CD,
E5M5CD,
E5M8CD,
E5M7CD,
E5NBCD,
E5M9CD,
E5B340,
E5NCCD,
E5E5F1,
E5E5F2,
E5E5F3,
E5E5F4,
E5E5F5,
E5E5F6,
E5E5F7,
E5E5F8,
E5BRNC,
E5S1NC,
E5S2NC,
E5OSAC,
E5SUD1,
E5SUD2,
E5SUD3,
E5SUD4,
E5SUD5,
E5SUD6,
E5SUC1,
E5SUC2,
E5SUC3,
E5SUC4,
E5SUC5,
E5SUC6,
E5SUS1,
E5SUS2,
E5SUS3,
E5SUS4,
E5SUF1,
E5SUF2,
E5SUF3,
E5SUF4,
E5SUF5,
E5SUF6,
E5SUF7,
E5SUF8,
E5SUF9,
E5SUFA,
E5SUFB,
E5SUFC,
E5SUFD,
E5SUFE,
E5SUFF,
E5SUFG,
E5SUFH,
E5SUFI,
E5SUFJ,
E5SUFK

) 

VALUES 

(

TEMP.E5MINB,
TEMP.E5E6CD,
TEMP.E5E0CD,
TEMP.E5MPNB,
TEMP.E5RZST,
TEMP.E5R0ST,
TEMP.E5RXST,
TEMP.E5B300,
TEMP.E5TRRF,
TEMP.E5GPMT,
TEMP.E5E0F8,
TEMP.E5MANU,
TEMP.E5MASE,
TEMP.E5EDNO,
TEMP.E5RKRS,
TEMP.E5SDSQ,
TEMP.E5SFEN,
TEMP.E5CVSQ,
TEMP.E5CVEN,
TEMP.E5N1CD,
TEMP.E5G0PY,
TEMP.E5PRCO,
TEMP.E5D5BX,
TEMP.E5CNCD,
TEMP.E5M1CD,
TEMP.E5M0CD,
TEMP.E5TAJA,
TEMP.E5TAJB,
TEMP.E5GRII,
TEMP.E5DJD1,
TEMP.E5FGTD,
TEMP.E5TAQR,
TEMP.E5TAQS,
TEMP.E5TAQU,
TEMP.E5PGTX,
TEMP.E5TAQV,
TEMP.E5TARK,
TEMP.E5TARL,
TEMP.E5TARN,
TEMP.E5TARM,
TEMP.E5TARC,
TEMP.E5TARA,
TEMP.E5TARB,
TEMP.E5TARH,
TEMP.E5TARE,
TEMP.E5TARG,
TEMP.E5E5AA,
TEMP.E5E5AB,
TEMP.E5N2CD,
TEMP.E5B347,
TEMP.E5E5A7,
TEMP.E5E5A8,
TEMP.E5E5A9,
TEMP.E5TARI,
TEMP.E5E5D1,
TEMP.E5E5D2,
TEMP.E5SIDT,
TEMP.E5SQTX,
TEMP.E5MMNB,
TEMP.E5AKDT,
TEMP.E5OANB,
TEMP.E5NRGU,
TEMP.E5ABDT,
TEMP.E5MNNB,
TEMP.E5R3ST,
TEMP.E5R2ST,
TEMP.E5R9ST,
TEMP.E5SAST,
TEMP.E5DEIS,
TEMP.E5M2CD,
TEMP.E5OICD,
TEMP.E5M4CD,
TEMP.E5M3CD,
TEMP.E5M6CD,
TEMP.E5M5CD,
TEMP.E5M8CD,
TEMP.E5M7CD,
TEMP.E5NBCD,
TEMP.E5M9CD,
TEMP.E5B340,
TEMP.E5NCCD,
TEMP.E5E5F1,
TEMP.E5E5F2,
TEMP.E5E5F3,
TEMP.E5E5F4,
TEMP.E5E5F5,
TEMP.E5E5F6,
TEMP.E5E5F7,
TEMP.E5E5F8,
TEMP.E5BRNC,
TEMP.E5S1NC,
TEMP.E5S2NC,
TEMP.E5OSAC,
TEMP.E5SUD1,
TEMP.E5SUD2,
TEMP.E5SUD3,
TEMP.E5SUD4,
TEMP.E5SUD5,
TEMP.E5SUD6,
TEMP.E5SUC1,
TEMP.E5SUC2,
TEMP.E5SUC3,
TEMP.E5SUC4,
TEMP.E5SUC5,
TEMP.E5SUC6,
TEMP.E5SUS1,
TEMP.E5SUS2,
TEMP.E5SUS3,
TEMP.E5SUS4,
TEMP.E5SUF1,
TEMP.E5SUF2,
TEMP.E5SUF3,
TEMP.E5SUF4,
TEMP.E5SUF5,
TEMP.E5SUF6,
TEMP.E5SUF7,
TEMP.E5SUF8,
TEMP.E5SUF9,
TEMP.E5SUFA,
TEMP.E5SUFB,
TEMP.E5SUFC,
TEMP.E5SUFD,
TEMP.E5SUFE,
TEMP.E5SUFF,
TEMP.E5SUFG,
TEMP.E5SUFH,
TEMP.E5SUFI,
TEMP.E5SUFJ,
TEMP.E5SUFK



);





ALTER INDEX [ix_1] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_3] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_4] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_5] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_6] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_7] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [ix_8] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [IX01_ZSE5DF00] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 
ALTER INDEX [IX02_ZSE5DF00] ON SRC_GENIUS_DB.[dbo].[ZSE5DF00_StatisticsPosting] REBUILD WITH (maxdop = 8, sort_in_tempdb = on, fillfactor=100) 



						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

