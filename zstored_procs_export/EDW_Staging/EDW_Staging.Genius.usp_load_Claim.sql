-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Claim

CREATE   PROCEDURE  [Genius].[usp_load_Claim]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Load Genius.HASH_FinalizeReopenLog & Genius.Claim
**		02/02/2021  JJ				Populate CLAIMANT_REOPENED_DATE Field				
**************************************************************************************************/
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Genius';

		TRUNCATE TABLE EDW_Staging.Genius.Claim

		CREATE TABLE #Hash_FinaliseReopenLog(
			[S1FANO] [numeric](9, 0) NULL,
			[claimclosedDate] [datetime] NULL
		)

        INSERT INTO #Hash_FinaliseReopenLog (
			[S1FANO],
			[claimclosedDate]
		) 
			select DISTINCT
			s2.S1FANO,
			s2.claimclosedDate
			from (
			select distinct
			FAFANO, 
			FAFAMS, 
			FAFANG, 
			FAFAMR, 
			replace(FAFATL,char(13),'') as FAFATL,
			case FAFADL when '0' then '1000101' else FAFADL end as FAFADL,
			case FAFADT when '0' then '1000101' else FAFADT end as FAFADT,
			FAFADQ, 
			case FAFADE when '0' then '1000101' else FAFADE end as FAFADE,
			case FAFADA when '0' then '1000101' else FAFADA end as FAFADA,
			case FAFAAD when '0' then '1000101' else FAFAAD end as FAFAAD,
			FAFACC, 
			FAFAIN, 
			FAFALB, 
			FAFAB1, 
			FAFAB2, 
			FAFAAC, 
			FAFA1L, 
			FAFA2L, 
			FAFA3L, 
			FAFA4L, 
			upper(FAFA1C) as FAFA1C, 
			FAFA2C, 
			FAFA3C, 
			FAFAL1, 
			FAFAL2, 
			FAFAL3, 
			FAFAL4, 
			FAFAL5,
			FAFAL6, 
			FAFAHB, 
			FAFALM, 
			FAFALS, 
			FAFARN, 
			FAFADU, 
			FAFAV2, 
			FAFAV1, 
			FAFAV3, 
			FAFAV4, 
			FAFAV5, 
			FAFAV6, 
			FAFAUU, 
			FAFADC, 
			FAFANU, 
			FAFASE,
			FBFBSS,
			LAYER_CD,
			FBFBSD,
			mstr_pol_cd,
			FAFAAQ
			from 
			(
			SELECT distinct 
			ZKFA.FAFANO, 
			ZKFA.FAFAMS, 
			ZKFA.FAFANG, 
			ZKFA.FAFAMR, 
			replace(ZKFA.FAFATL,char(13),'') as FAFATL,
			case ZKFA.FAFADL when '0' then '1000101' else ZKFA.FAFADL end as FAFADL,
			case ZKFA.FAFADT when '0' then '1000101' else ZKFA.FAFADT end as FAFADT,
			ZKFA.FAFADQ, 
			case ZKFA.FAFADE when '0' then '1000101' else ZKFA.FAFADE end as FAFADE,
			case ZKFA.FAFADA when '0' then '1000101' else ZKFA.FAFADA end as FAFADA,
			case ZKFA.FAFAAD when '0' then '1000101' else ZKFA.FAFAAD end as FAFAAD,
			ZKFA.FAFACC, 
			ZKFA.FAFAIN, 
			ZKFA.FAFALB, 
			ZKFA.FAFAB1, 
			ZKFA.FAFAB2, 
			ZKFA.FAFAAC, 
			ZKFA.FAFA1L, 
			ZKFA.FAFA2L, 
			ZKFA.FAFA3L, 
			ZKFA.FAFA4L, 
			ZKFA.FAFA1C, 
			ZKFA.FAFA2C, 
			ZKFA.FAFA3C, 
			ZKFA.FAFAL1, 
			ZKFA.FAFAL2, 
			ZKFA.FAFAL3, 
			ZKFA.FAFAL4, 
			ltrim(rtrim(FAFAHC)) AS FAFAL5,
			ZKFA.FAFAL6, 
			ZKFA.FAFAHB, 
			case ZKFA.FAFALM when '0' then '1000101' else ZKFA.FAFALM end as FAFALM, 
			case ZKFA.FAFALS when '0' then '1000101' else ZKFA.FAFALS end as FAFALS, 
			case ZKFA.FAFARN when '0' then '1000101' else ZKFA.FAFARN end as FAFARN, 
			case ZKFA.FAFADU when '0' then '1000101' else ZKFA.FAFADU end as FAFADU, 
			ZKFA.FAFAV2, 
			ZKFA.FAFAV1, 
			ZKFA.FAFAV3, 
			ZKFA.FAFAV4, 
			ZKFA.FAFAV5, 
			ZKFA.FAFAV6, 
			ZKFA.FAFAUU, 
			ZKFA.FAFADC, 
			ZKFA.FAFANU, 
			ZKFA.FAFASE,
			isnull(ZKFB.FBFBSS,'') as FBFBSS,
			case when FBK91C <> '*BK' then FBK91C else '' end as LAYER_CD,
			isnull(ZKFB.FBFBSD,'') as FBFBSD,
			case when FBK91C <> '*BK' then (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(FBK91C,'')+isnull(ZKFB.FBFBSD,'')) else (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(ZKFB.FBFBSD,'')) end as mstr_pol_cd,
			CASE FAFAAQ WHEN 'A' THEN 'Adjuster' when 'B' THEN 'Broker' WHEN 'C' THEN 'Direct From Client' WHEN 'U' THEN 'Unified Claims Office' WHEN 'L' THEN 'London Market Claims Serv' WHEN 'W' THEN 'Workshop' ELSE 'Uncoded' end as FAFAAQ
			FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZKFA.FAFANU = ZUMA.MAMANU AND 
								  ZKFA.FAFASE = ZUMA.MAMASE
			where ZKFA.FAFANO in (select FAFANO from EDW_Staging.Genius.MAP_Claims_CDC)
      
			UNION ALL

			SELECT distinct 
			ZKFA.FAFANO, 
			ZKFA.FAFAMS, 
			ZKFA.FAFANG, 
			ZKFA.FAFAMR, 
			replace(ZKFA.FAFATL,char(13),'') as FAFATL,
			case ZKFA.FAFADL when '0' then '1000101' else ZKFA.FAFADL end as FAFADL,
			case ZKFA.FAFADT when '0' then '1000101' else ZKFA.FAFADT end as FAFADT,
			ZKFA.FAFADQ, 
			case ZKFA.FAFADE when '0' then '1000101' else ZKFA.FAFADE end as FAFADE,
			case ZKFA.FAFADA when '0' then '1000101' else ZKFA.FAFADA end as FAFADA,
			case ZKFA.FAFAAD when '0' then '1000101' else ZKFA.FAFAAD end as FAFAAD,
			ZKFA.FAFACC, 
			ZKFA.FAFAIN, 
			ZKFA.FAFALB, 
			ZKFA.FAFAB1, 
			ZKFA.FAFAB2, 
			ZKFA.FAFAAC, 
			ZKFA.FAFA1L, 
			ZKFA.FAFA2L, 
			ZKFA.FAFA3L, 
			ZKFA.FAFA4L, 
			ZKFA.FAFA1C, 
			ZKFA.FAFA2C, 
			ZKFA.FAFA3C, 
			ZKFA.FAFAL1, 
			ZKFA.FAFAL2, 
			ZKFA.FAFAL3, 
			ZKFA.FAFAL4, 
			ltrim(rtrim(FAFAHC)) AS FAFAL5,
			ZKFA.FAFAL6, 
			ZKFA.FAFAHB, 
			case ZKFA.FAFALM when '0' then '1000101' else ZKFA.FAFALM end as FAFALM, 
			case ZKFA.FAFALS when '0' then '1000101' else ZKFA.FAFALS end as FAFALS, 
			case ZKFA.FAFARN when '0' then '1000101' else ZKFA.FAFARN end as FAFARN, 
			case ZKFA.FAFADU when '0' then '1000101' else ZKFA.FAFADU end as FAFADU, 
			ZKFA.FAFAV2, 
			ZKFA.FAFAV1, 
			ZKFA.FAFAV3, 
			ZKFA.FAFAV4, 
			ZKFA.FAFAV5, 
			ZKFA.FAFAV6, 
			ZKFA.FAFAUU, 
			ZKFA.FAFADC, 
			ZKFA.FAFANU, 
			ZKFA.FAFASE,
			isnull(ZKFB.FBFBSS,''),
			case when FBK91C <> '*BK' then FBK91C else '' end as LAYER_CD,
			isnull(ZKFB.FBFBSD,''),
			case when FBK91C <> '*BK' then (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(FBK91C,'')+isnull(ZKFB.FBFBSD,'')) else (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(ZKFB.FBFBSD,'')) end as mstr_pol_cd,
			CASE FAFAAQ WHEN 'A' THEN 'Adjuster' when 'B' THEN 'Broker' WHEN 'C' THEN 'Direct From Client' WHEN 'U' THEN 'Unified Claims Office' WHEN 'L' THEN 'London Market Claims Serv' WHEN 'W' THEN 'Workshop' ELSE 'Uncoded' end as FAFAAQ
			FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZKFA.FAFANU = ZUMA.MAMANU AND 
								  ZKFA.FAFASE = ZUMA.MAMASE
			where rtrim(ZKFA.FAFANO)
			COLLATE SQL_Latin1_General_CP1_CI_AS not in (
			select distinct clm_cd from edw_preprod.cognos.att_clm
			)
			) T1)s1
      
			inner join 

			(SELECT     
			S1FANO, 
			MAX(CONVERT(DATETIME,CASE WHEN LEN(S1DJD1) <> 7 THEN '01/01/1900' ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),S1DJD1), 2, 6))), 4), 2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),S1DJD1), 2, 6))), 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9),S1DJD1), 2, 6))), 2) END)) As claimclosedDate
			FROM         SRC_GENIUS_DB.dbo.ZKS1DF00_ClaimFinaliseReopenLog
			GROUP BY S1FANO, S1S1FR
			HAVING      (S1S1FR IN ('1', 'L')))s2

			on s1.FAFANO = s2.S1FANO


        INSERT INTO Genius.Claim (
			[CLM_CD]
			,[CLM_NAME]
			,[CLM_MST_REF]
			,[MSTR_PLCY_CD]
			,[CLM_TYPE_CD]
			,[CLM_STAT_CD]
			,[LOSS_BRKR_REF1]
			,[LOSS_BRKR_REF2]
			,[DT_LOSS_FROM]
			,[DT_LOSS_TO]
			,[EVNT_DT]
			,[ADVSD_DT]
			,[ATTACH_DT]
			,[DT_LAST_MVMT]
			,[DT_LAST_SEEN]
			,[NEXT_REV_DT]
			,[DT_LAST_UPDT]
			,[CLM_CLSD_DT]
			,[DT_LOSS_QUAL_CD]
			,[LVL1_CAT_CD]
			,[LVL2_CAT_CD]
			,[LVL3_CAT_CD]
			,[HNDL_BRANCH_CD]
			,[ORGN_BRANCH_CD]
			,[SBRGTN_CD]
			,[DNL_REASON_CD]
			,[ACTN_CD]
			,[CLM_HNDLR_CD]
			,[EMP_CLM_HNDLR_CD]
			,[INTGRTD_OCC_CD]
			,[NRTV_GRP_CD]
			,[CLMT_CD]
			,[LOSS_BRKR_CD]
			,[ASSRD_CD]
			,[USR_LAST_UPDT_CD]
			,[LOSS_AREA_CD]
			,[LOSS_CAUSE_CD]
			,[LOSS_ANLYS2_CD]
			,[LOSS_ANLYS3_CD]
			,[LOSS_ANLYS4_CD]
			,[ADVICE_TYPE_QUALIFIER]
			,[DIARY_DUE_DT]
			,[DIARY_FREQ]
			,[DIARY_EMPLOYEE_NM]
			,source_key
			,CLAIMANT_REOPENED_DATE
		) 
			select distinct
			TRIM(CAST(s1.FAFANO as char(200))) as clm_cd,
			s1.CLM_NAME,
			TRIM(s1.FAFAMR) AS clm_mst_ref, 
			TRIM(max(s1.mstr_pol_cd)),
			--(select max(s1.mstr_pol_cd) from SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster Z where Z.FAFANO = s1.FAFANO group by s1.FAFANO) as mstr_pol_cd,
			s1.CLM_TYPE_CD,
			s1.CLM_STAT_CD,
			TRIM(s1.FAFAB1) AS loss_brkr_ref1, 
			TRIM(s1.FAFAB2) AS loss_brkr_ref2,
			s1.DT_LOSS_FROM,
			s1.DT_LOSS_TO,
			s1.EVNT_DT,
			s1.ADVSD_DT,
			s1.ATTACH_DT,
			s1.DT_LAST_MVMT,
			s1.DT_LAST_SEEN,  
			s1.NEXT_REV_DT, 
			s1.DT_LAST_UPDT,
			CASE WHEN s1.CLM_STAT_CD = '4' 
			THEN EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(CONVERT(VARCHAR,s2.claimcloseddate,101),'01/01/1900')  
			ELSE '01/01/1900' END AS CLM_CLSD_DT, 
			s1.DT_LOSS_QUAL_CD,	
			s1.LVL1_CAT_CD, 
			s1.LVL2_CAT_CD,
			s1.LVL3_CAT_CD, 
			s1.HNDL_BRANCH_CD, 
			s1.ORGN_BRANCH_CD,
			s1.SBRGTN_CD,
			s1.DNL_REASON_CD, 
			s1.ACTN_CD, 
			s1.CLM_HNDLR_CD ,
			s1.EMP_CLM_HNDLR_CD , 
			s1.INTGRTD_OCC_CD, 			
			s1.NRTV_GRP_CD,
			s1.CLMT_CD,
			s1.LOSS_BRKR_CD,
			s1.ASSRD_CD,
			s1.USR_LAST_UPDT_CD,
			s1.LOSS_AREA_CD, 
			s1.LOSS_CAUSE_CD,
			s1.LOSS_ANLYS2_CD,
			s1.LOSS_ANLYS3_CD,
			s1.LOSS_ANLYS4_CD,
			FAFAAQ AS ADVICE_TYPE_QUALIFIER,
			NULL AS DIARY_DUE_DT,
			NULL AS DIARY_FREQ,
			NULL AS DIARY_EMPLOYEE_NM,
			@source_key,
			CLM_Reopened.MaxEventDate AS CLAIMANT_REOPENED_DATE
			FROM
			(
			select distinct 
			FAFANO, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(RIGHT(FAFAMS,1),'-9999') as CLM_STAT_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(SUBSTRING(FAFAMS,1,1),'-9999') as CLM_TYPE_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFANG,'-9999') as NRTV_GRP_CD,
			FAFAMR, 
			replace(replace((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(replace(FAFATL,char(13),''), 'Uncoded')) ,',',' ') ,'  ',' ') as CLM_NAME,
			case FAFADL when '0' then '1000101' else EDW_Staging.dbo.udfOconv(FAFADL) end as DT_LOSS_FROM,
			case FAFADT when '0' then '1000101' else EDW_Staging.dbo.udfOconv(FAFADT) end as DT_LOSS_TO,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFADQ,'-9999') as DT_LOSS_QUAL_CD,
			case FAFADE when '0' then '1000101' else EDW_Staging.dbo.udfOconv(FAFADE) end as EVNT_DT,
			case FAFADA when '0' then '1000101' else EDW_Staging.dbo.udfOconv(FAFADA) end as ADVSD_DT,
			case FAFAAD when '0' then '1000101' else EDW_Staging.dbo.udfOconv(FAFAAD) end as ATTACH_DT,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFACC,'-9999') as CLMT_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAIN,'-9999') as ASSRD_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFALB,'-9999') as LOSS_BRKR_CD,
			FAFAB1, 
			FAFAB2, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAAC,'-9999') as LOSS_AREA_CD, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA1L,'-9999') as LOSS_CAUSE_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA2L,'-9999') as LOSS_ANLYS2_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA3L,'-9999') as LOSS_ANLYS3_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA4L,'-9999') as LOSS_ANLYS4_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(upper(FAFA1C),'-9999') as LVL1_CAT_CD, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA2C,'-9999') as LVL2_CAT_CD,
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFA3C,'-9999') as LVL3_CAT_CD, 
			FAFAL1, 
			FAFAL2, 
			FAFAL3, 
			FAFAL4, 
			FAFAL5,
			FAFAL6, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAHB,'-9999') as HNDL_BRANCH_CD , 
			EDW_Staging.dbo.udfOconv(FAFALM) as DT_LAST_MVMT, 
			EDW_Staging.dbo.udfOconv(FAFALS)as DT_LAST_SEEN, 
			EDW_Staging.dbo.udfOconv(FAFARN)as NEXT_REV_DT, 
			EDW_Staging.dbo.udfOconv(FAFADU) as DT_LAST_UPDT, 
			case when (LEN(RTRIM(LTRIM(FAFAV1))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL1+FAFAV1,'-9999') end as ORGN_BRANCH_CD,  
			case when (LEN(RTRIM(LTRIM(FAFAV2))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL2+FAFAV2,'-9999') end  as SBRGTN_CD, 
			case when (LEN(RTRIM(LTRIM(FAFAV3))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL3+FAFAV3,'-9999') end as DNL_REASON_CD, 
			case when (LEN(RTRIM(LTRIM(FAFAV4))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL4+FAFAV4,'-9999') end as ACTN_CD, 
			case when (LEN(RTRIM(LTRIM(FAFAL5))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL5,'-9999') end as CLM_HNDLR_CD , 
			case when (LEN(RTRIM(LTRIM(FAFAV6))) = 0 ) THEN '-9999' ELSE EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAL6+FAFAV6,'-9999') end as INTGRTD_OCC_CD,  
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFAUU,'-9999') as USR_LAST_UPDT_CD, 
			EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FAFADC,'-9999') as EMP_CLM_HNDLR_CD , 
			FAFANU, 
			FAFASE,
			FBFBSS,
			LAYER_CD,
			FBFBSD,
			mstr_pol_cd,
			FAFAAQ
			from 
			(
			SELECT distinct 
			ZKFA.FAFANO, 
			ZKFA.FAFAMS, 
			ZKFA.FAFANG, 
			ZKFA.FAFAMR, 
			replace(ZKFA.FAFATL,char(13),'') as FAFATL,
			case ZKFA.FAFADL when '0' then '1000101' else ZKFA.FAFADL end as FAFADL,
			case ZKFA.FAFADT when '0' then '1000101' else ZKFA.FAFADT end as FAFADT,
			ZKFA.FAFADQ, 
			case ZKFA.FAFADE when '0' then '1000101' else ZKFA.FAFADE end as FAFADE,
			case ZKFA.FAFADA when '0' then '1000101' else ZKFA.FAFADA end as FAFADA,
			case ZKFA.FAFAAD when '0' then '1000101' else ZKFA.FAFAAD end as FAFAAD,
			ZKFA.FAFACC, 
			ZKFA.FAFAIN, 
			ZKFA.FAFALB, 
			ZKFA.FAFAB1, 
			ZKFA.FAFAB2, 
			ZKFA.FAFAAC, 
			ZKFA.FAFA1L, 
			ZKFA.FAFA2L, 
			ZKFA.FAFA3L, 
			ZKFA.FAFA4L, 
			ZKFA.FAFA1C, 
			ZKFA.FAFA2C, 
			ZKFA.FAFA3C, 
			ZKFA.FAFAL1, 
			ZKFA.FAFAL2, 
			ZKFA.FAFAL3, 
			ZKFA.FAFAL4, 
			ltrim(rtrim(FAFAHC)) AS FAFAL5,
			ZKFA.FAFAL6, 
			ZKFA.FAFAHB, 
			case ZKFA.FAFALM when '0' then '1000101' else ZKFA.FAFALM end as FAFALM, 
			case ZKFA.FAFALS when '0' then '1000101' else ZKFA.FAFALS end as FAFALS, 
			case ZKFA.FAFARN when '0' then '1000101' else ZKFA.FAFARN end as FAFARN, 
			case ZKFA.FAFADU when '0' then '1000101' else ZKFA.FAFADU end as FAFADU, 
			ZKFA.FAFAV2, 
			ZKFA.FAFAV1, 
			ZKFA.FAFAV3, 
			ZKFA.FAFAV4, 
			ZKFA.FAFAV5, 
			ZKFA.FAFAV6, 
			ZKFA.FAFAUU, 
			ZKFA.FAFADC, 
			ZKFA.FAFANU, 
			ZKFA.FAFASE,
			isnull(ZKFB.FBFBSS,'') as FBFBSS,
			case when FBK91C <> '*BK' then FBK91C else '' end as LAYER_CD,
			isnull(ZKFB.FBFBSD,'') as FBFBSD,
			case when FBK91C <> '*BK' then (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(FBK91C,'')+isnull(ZKFB.FBFBSD,'')) else (ZKFA.FAFANU+ZKFA.FAFASE+isnull(ZKFB.FBFBSS,'')+isnull(ZKFB.FBFBSD,'')) end as mstr_pol_cd,
			CASE FAFAAQ WHEN 'A' THEN 'Adjuster' when 'B' THEN 'Broker' WHEN 'C' THEN 'Direct From Client' WHEN 'U' THEN 'Unified Claims Office' WHEN 'L' THEN 'London Market Claims Serv' WHEN 'W' THEN 'Workshop' ELSE 'Uncoded' end as FAFAAQ
			FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN
								  SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA ON ZKFA.FAFANU = ZUMA.MAMANU AND 
								  ZKFA.FAFASE = ZUMA.MAMASE
			where ZKFA.FAFANO in (select FAFANO from EDW_Staging.Genius.MAP_Claims_CDC)
			) T1
			)s1

			left outer  join 
			(
			SELECT     
			S1FANO, 
			claimclosedDate
			FROM         #Hash_FinaliseReopenLog)s2
			on s1.FAFANO = s2.S1FANO
			/* ADD  CLAIMANT_REOPENED_DATE FIELD FPR MCE*/
			LEFT JOIN  ( SELECT   CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI ClaimMasterRef ,
                                MAX(EDW_Staging.dbo.udfOconv(S1DJD1)) MaxEventDate,zkfa.FAFANO
                       FROM     SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa
                                INNER JOIN SRC_GENIUS_DB.dbo.ZKS1DF00_ClaimFinaliseReopenLog zks1 ON zkfa.FAFANO = zks1.S1FANO
                       WHERE    1 = 1
                                AND S1S1FR = '0'
								--AND FAFAMR = 'P019767/004-022'--DEBUG
                       GROUP BY CONVERT(VARCHAR(25), FAFAMR) COLLATE Latin1_General_CI_AI,zkfa.FAFANO
                     )CLM_Reopened
			ON CLM_Reopened.FAFANO=s1.FAFANO

			group by 
			s1.FAFANO,
			s1.CLM_NAME,
			s1.FAFAMR, 
			--s1.mstr_pol_cd)),
			s1.CLM_TYPE_CD,
			s1.CLM_STAT_CD,
			s1.FAFAB1, 
			s1.FAFAB2,
			s1.DT_LOSS_FROM,
			s1.DT_LOSS_TO,
			s1.EVNT_DT,
			s1.ADVSD_DT,
			s1.ATTACH_DT,
			s1.DT_LAST_MVMT,
			s1.DT_LAST_SEEN,  
			s1.NEXT_REV_DT, 
			s1.DT_LAST_UPDT,
			s2.claimcloseddate,			
			s1.DT_LOSS_QUAL_CD,	
			s1.LVL1_CAT_CD, 
			s1.LVL2_CAT_CD,
			s1.LVL3_CAT_CD, 
			s1.HNDL_BRANCH_CD, 
			s1.ORGN_BRANCH_CD,
			s1.SBRGTN_CD,
			s1.DNL_REASON_CD, 
			s1.ACTN_CD, 
			s1.CLM_HNDLR_CD ,
			s1.EMP_CLM_HNDLR_CD , 
			s1.INTGRTD_OCC_CD, 			
			s1.NRTV_GRP_CD,
			s1.CLMT_CD,
			s1.LOSS_BRKR_CD,
			s1.ASSRD_CD,
			s1.USR_LAST_UPDT_CD,
			s1.LOSS_AREA_CD, 
			s1.LOSS_CAUSE_CD,
			s1.LOSS_ANLYS2_CD,
			s1.LOSS_ANLYS3_CD,
			s1.LOSS_ANLYS4_CD,
			FAFAAQ,
			CLM_Reopened.MaxEventDate

			UPDATE EDW_Staging.Genius.Claim
			SET HNDL_BRANCH_CD = bm.SUNBranch
			FROM EDW_Staging.Genius.Claim cc
			inner join EDW_Staging.dbo._USBranchMappings bm
			ON bm.Branch = cc.HNDL_BRANCH_CD
      
      /*
      -- Don't think we need to include an 'Uncoded' claim
			INSERT INTO edw_staging.Genius.Claim (
					[CLM_CD]
				  ,[CLM_NAME]
				  ,[CLM_MST_REF]
				  ,[MSTR_PLCY_CD]
				  ,[CLM_TYPE_CD]
				  ,[CLM_STAT_CD]
				  ,[LOSS_BRKR_REF1]
				  ,[LOSS_BRKR_REF2]
				  ,[DT_LOSS_FROM]
				  ,[DT_LOSS_TO]
				  ,[EVNT_DT]
				  ,[ADVSD_DT]
				  ,[ATTACH_DT]
				  ,[DT_LAST_MVMT]
				  ,[DT_LAST_SEEN]
				  ,[NEXT_REV_DT]
				  ,[DT_LAST_UPDT]
				  ,[CLM_CLSD_DT]
				  ,[DT_LOSS_QUAL_CD]
				  ,[LVL1_CAT_CD]
				  ,[LVL2_CAT_CD]
				  ,[LVL3_CAT_CD]
				  ,[HNDL_BRANCH_CD]
				  ,[ORGN_BRANCH_CD]
				  ,[SBRGTN_CD]
				  ,[DNL_REASON_CD]
				  ,[ACTN_CD]
				  ,[CLM_HNDLR_CD]
				  ,[EMP_CLM_HNDLR_CD]
				  ,[INTGRTD_OCC_CD]
				  ,[NRTV_GRP_CD]
				  ,[CLMT_CD]
				  ,[LOSS_BRKR_CD]
				  ,[ASSRD_CD]
				  ,[USR_LAST_UPDT_CD]
				  ,[LOSS_AREA_CD]
				  ,[LOSS_CAUSE_CD]
				  ,[LOSS_ANLYS2_CD]
				  ,[LOSS_ANLYS3_CD]
				  ,[LOSS_ANLYS4_CD]
				  ,[ADVICE_TYPE_QUALIFIER]
				  ,[DIARY_DUE_DT]
				  ,[DIARY_FREQ]
				  ,[DIARY_EMPLOYEE_NM]
				  ,source_key
			) 
			VALUES (
				'-9999','Uncoded','-9999','-9999','-9999','-9999','-9999','-9999','01/01/1900','01/01/1900',
				'01/01/1900','01/01/1900','01/01/2001','01/01/1900','01/01/1900','01/01/1900','01/01/1900','01/01/1900','-9999','-9999',	
				'-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999',	
				'-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999',	
				'NULL','NULL','NULL','NULL', @source_key
			)
      */
------------------------------------------------------------------------------------

--Updates from usp_PostETLDataCleanup_Claim
		update edw_staging.Genius.Claim
			set evnt_dt = '01/01/1900'
		where len(evnt_dt) <> 10

		update edw_staging.Genius.Claim
			set dt_loss_to = '01/01/1900'
		where len(dt_loss_to) <> 10

		update edw_staging.Genius.Claim
			set dt_last_mvmt = '01/01/1900'
		where len(dt_last_mvmt) <> 10

		update edw_staging.Genius.Claim
		set next_rev_dt = '01/01/1900'
		where len(next_rev_dt) <> 10

		update edw_staging.Genius.Claim
		set attach_dt ='08/30/2004'
		where CLM_MST_REF IN ('C000852/002-001','C000852/002-002')

		-- update handling branch
		update edw_staging.Genius.Claim
			set hndl_branch_cd = bm.SUNBranch
		from edw_staging.Genius.Claim clm
				left outer join edw_staging.dbo._USBranchMappings bm
					on clm.hndl_branch_cd = bm.branch
		where clm.hndl_branch_cd <> bm.sunbranch
--End updates from usp_PostETLDataCleanup_Claim
--Updates from usp_stg_Claim_US_CATS
		-- First add any cats which do not exist in the cats table
		INSERT INTO edw_staging.[genius].[ClaimLevel1Catastrophe]
				(LVL1_CAT_CD
				, LVL1_CAT_NAME
				, LVL1_CAT_QUAL) 
			SELECT DISTINCT UPPER(MAP_US_CLM_CATS.CAT_CD) AS LVL1_CAT_CD
							, 'Uncoded' AS LVL1_CAT_NAME
							, 'Uncoded' as LVL1_CAT_QUAL
				FROM         edw_staging.[genius].[ClaimLevel1Catastrophe] lv1cat 
						RIGHT OUTER JOIN   edw_staging.dbo.MAP_US_CLM_CATS 
								ON lv1cat.LVL1_CAT_CD = MAP_US_CLM_CATS.CAT_CD
					WHERE     (lv1cat.LVL1_CAT_CD IS NULL)



		-- now update the staging table with the new cats only where the current cat is uncoded -9999
		update edw_staging.Genius.Claim 
			set LVL1_CAT_CD = upper(mapcats.CAT_CD)
		FROM         edw_staging.Genius.Claim clm 
						INNER JOIN edw_staging.dbo.MAP_US_CLM_CATS mapcats
								ON mapcats.CLM_MSTR_REF = clm.CLM_MST_REF 
		WHERE clm.LVL1_CAT_CD = '-9999'
--End updates from usp_stg_Claim_US_CATS
--Updates from usp_stg_Claim_US_DUPES
		delete FROM  edw_staging.Genius.Claim 
		where CLM_CD in (
						select FANO 
						from edw_staging.dbo.MAP_US_CLM_DUPLICATE_MASTER
						)
--End updates from usp_stg_Claim_US_DUPES
------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.Claim
	

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

  BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );


    END CATCH;	
	


