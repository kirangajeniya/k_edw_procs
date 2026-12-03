-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_T_Code_history


CREATE PROCEDURE dbo.usp_populate_T_Code_history
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_T_Code_history
	**		Desc:	
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/4/2015	Max Gluzman		Initial Version
	**		2019-01-30	Max Hill		Fix Participants and add FairfaxAbbrv
	**		2019-02-05	Max Hill		EUC - Solvency Class Code in L10
	**		2024-05-10	Ben Renshaw		Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
	**
	******************************************************************************/
	
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
	SET @vn_max_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_event_id)


    BEGIN TRY 

        BEGIN TRANSACTION 
		

		----- Openbox


--		;with EP_GP_LLYDS_CTE AS 
--		( 
--		SELECT * FROM (SELECT policyNumber, E.T2Code collate database_Default as T2Code,E.T9Code collate database_Default as T9Code,AccountingDate
--		,ROW_NUMBER() OVER(PARTITION BY policyNumber ORDER BY AccountingDate DESC) AS Row 
--		FROM edw_preprod.lloyds.tbl_ep_gp_llyds E
--			where businesstype='Assumed'
--		and PolicySource='Openbox'
--		)a where row=1
--		)
		
--		--UPDATE  EDW_PREPROD.dbo.MAP_CONTRACT_EDW
--		-- set 
--		-- Financial_LOB = E.T2Code,
--		-- SunBranchCode= 'LLY',
--		-- InsurerCode= 'LSL',
--		-- T9_Code = E.T9Code,
--		-- Lloydsflag=1
----		SELECT M.Financial_LOB, M.T9_Code, M.SunBranchCode,M.InsurerCode
--		FROM  EDW_PREPROD.dbo.MAP_CONTRACT_EDW M 
--		 INNER join   EP_GP_LLYDS_CTE E  on M.Contract_Reference = E.policyNumber
--		where (
--		ISNULL(M.Financial_LOB,'') <> E.T2Code 
--		or isnull(M.SunBranchCode,'') <> 'LLY' 
--		or isnull(M.InsurerCode,'') <> 'LSL' 
--		or isnull(M.T9_Code,'') <>  E.T9Code
--		)
--		and Lloydsflag = 1;


		--- Logic to update T_Code_History table


			CREATE TABLE #T (
				[Contract_NBR]	varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[lob_name]		varchar		(255)	COLLATE Latin1_General_CI_AI NULL,
				aslob			varchar		(10)	COLLATE Latin1_General_CI_AI NULL,
				[RPT_OFF_NAME]	varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[DIV_NAME]		varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[DEPT_NAME]		varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[SUB_DEPT_NAME]	varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[CLMS_PROCSS_CLM_DEPT]	char(1)		COLLATE Latin1_General_CI_AI NULL,
				[remit_days]	INT		,
				[T2_CODE]		varchar		(10)	COLLATE Latin1_General_CI_AI NULL,
				[T7_CODE]		varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				[T9_CODE]		char		(1)		COLLATE Latin1_General_CI_AI NULL,
				[T8_CODE]		varchar		(20)	COLLATE Latin1_General_CI_AI NULL,
				[ICP_CEDED_FLG]	CHAR		(1)		COLLATE Latin1_General_CI_AI NULL,
				[MBU]			CHAR		(3)		COLLATE Latin1_General_CI_AI NULL,
			    [L01]			CHAR		(3)		COLLATE Latin1_General_CI_AI NULL,
			    [L02]			CHAR		(3)		COLLATE Latin1_General_CI_AI NULL ,
			    [L03]			VARCHAR		(7)		COLLATE Latin1_General_CI_AI NULL ,
			    --[L04]			VARCHAR		(9)		COLLATE Latin1_General_CI_AI NULL ,
			    --[L05]			VARCHAR		(8) 	COLLATE Latin1_General_CI_AI NULL ,
			    [L06]			CHAR		(4)		COLLATE Latin1_General_CI_AI NULL , 
			    [L07]			VARCHAR		(15) 	COLLATE Latin1_General_CI_AI NULL , 
			    --[L08]			VARCHAR		(15) 	COLLATE Latin1_General_CI_AI NULL , 
			    --[L09]			VARCHAR		(15) 	COLLATE Latin1_General_CI_AI NULL , 
			    [L10]			VARCHAR		(10) 	COLLATE Latin1_General_CI_AI NULL , 
			    [GD1]			VARCHAR		(10) 	COLLATE Latin1_General_CI_AI NULL , 
			    [RPTCURR1_CD]	CHAR		(3) 	COLLATE Latin1_General_CI_AI NULL , 
			    [RPTCURR2_CD]	CHAR		(3) 	COLLATE Latin1_General_CI_AI NULL ,
				[RowIsCurrent]	char		(1)		COLLATE Latin1_General_CI_AI NULL,
				solvency_II_regulatory_key INT											,
				[START_DATE]	datetime										 NULL,
				[END_DATE]		datetime										 NULL
				);

		


		SELECT *  into #T_Codes FROM  ( 
			SELECT distinct 
				RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
				RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
				RTRIM(LTRIM(AM.ASLOB))													COLLATE Latin1_General_CI_AI	AS ASLOB,
				RTRIM(LTRIM(ro.rpt_ofc_nm))												COLLATE Latin1_General_CI_AI	as RPT_OFF_NAME,
				RTRIM(LTRIM(sd.division_nm))											COLLATE Latin1_General_CI_AI	as DIV_NAME,
				RTRIM(LTRIM(sd.dept_nm))												COLLATE Latin1_General_CI_AI	as DEPT_NAME,
				RTRIM(LTRIM(SD.sub_dept_nm))											COLLATE Latin1_General_CI_AI	as SUB_DEPT_NAME,
				RTRIM(LTRIM(tm.clm_rpt_flg))											COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
				TM.remit_days,
				ISNULL(RTRIM(LTRIM(tm.assumed_ceded_flg)),'')							COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
				ISNULL(RTRIM(LTRIM(tm.icp_ceded_flg)),'')								COLLATE Latin1_General_CI_AI	as icp_ceded_flg,
				RTRIM(LTRIM(t2_code))													COLLATE Latin1_General_CI_AI	as t2_code,
				RTRIM(LTRIM(isnull(bm.BranchCode,'')))									COLLATE Latin1_General_CI_AI	as t7_code,
				RTRIM(LTRIM(SD.[pro_cas_flg])) 											COLLATE Latin1_General_CI_AI	as T9_code,
				--RTRIM(LTRIM(t9_Code))													COLLATE Latin1_General_CI_AI	as T9_code,
				isnull(convert(varchar(10),tm.offshore_onshore_cd), 'Uncoded')			COLLATE Latin1_General_CI_AI	as T8_code,
				MBU=L.MBU COLLATE Latin1_General_CI_AI	
				,l01=L.l1 COLLATE Latin1_General_CI_AI	
				,L02=lmap.l02 COLLATE Latin1_General_CI_AI
				,L03=lmap.l03 COLLATE Latin1_General_CI_AI
				,L06=l.l6  COLLATE Latin1_General_CI_AI	
				,l07= (SOLII_L.Fairfax_LOB_LCode + ISNULL(CONVERT(VARCHAR(250), CM.FairFaxAbbrv_Code COLLATE DATABASE_DEFAULT),'ZZZ'))   COLLATE Latin1_General_CI_AI	
				,l10= 
				CASE 
					WHEN ro.rpt_ofc_nm IN ('Miami','NY Treaty','NY Fac') then A.ASLOBCode 
					--WHEN ro.rpt_ofc_nm IN ('Labuan')    AND tm.offshore_onshore_cd='SGTF' then 'MYTF'  
					--WHEN ro.rpt_ofc_nm IN ('Labuan')    AND tm.offshore_onshore_cd='OFSG' then 'OFGTF'
					--WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='SGTF' then 'SGTF'  
					--WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='OFSG' then 'OFGTF'
					WHEN ro.rpt_ofc_nm IN ('Labuan')   then 'MIF'
					WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='SGTF' then 'SIF'  
					WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='OFSG' then 'OIF'
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd='SGTF' then  cast (ad.und_yr as char(4))+'SGTF'  
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd='OFSG' then  cast (ad.und_yr as char(4))+'OFGTF'
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd IS null then  cast (ad.und_yr as char(4))
					WHEN ro.rpt_ofc_nm IN ('Miami Lloyds Coverholder')  then  cast (ad.und_yr as char(4)) 
					ELSE ''
				END 
				+
				CASE
					WHEN  ro.rpt_ofc_nm IN ('Labuan') AND XC.desc_txt IN ('Malaysia') THEN 'M'
					WHEN  ro.rpt_ofc_nm IN ('Singapore','Labuan') AND XC.desc_txt IN ('BRUNEI', 'CAMBODIA', 'INDONESIA', 'LAOS', 'Malaysia','MYANMAR', 'PHILIPPINE ISLANDS', 'THAILAND', 'VIETNAM (NORTH)')  THEN 'A'
					WHEN  ro.rpt_ofc_nm IN ('Singapore')  AND  XC.desc_txt IN ('Singapore') THEN 'S'
					WHEN  ro.rpt_ofc_nm IN ('Singapore','Labuan') THEN 'O'
					ELSE ''
				END
				+
				CASE 
					WHEN RO.rpt_ofc_nm IN ('Singapore','Labuan') THEN 
					SOLII_L.mas_CLASS
					ELSE ''
				END	COLLATE Latin1_General_CI_AI
				, RPTCURR1_CD=L.RPT_CURR_CODE_1 COLLATE Latin1_General_CI_AI	
				, RPTCURR2_CD=L.RPT_CURR_CODE_2 COLLATE Latin1_General_CI_AI	
				,GD1='TIRS' COLLATE Latin1_General_CI_AI	
				,solII.solvency_II_regulatory_key
		--	into #T_Codes
			FROM  				
				src_tirs_db.dbo.acct_byline ab
				inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
				left outer join SRC_TIRS_DB.dbo.xrf_rpt_ofc ro on  AD.rpt_ofc_cd = ro.rpt_ofc_cd
				left outer join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
				LEFT JOIN 
                        SRC_TIRS_DB.dbo.vw_producer P ON 
					 P.prod_key = tm.ceding_co_key
				   AND p.prod_br_key=TM.ceding_co_br_key
				   AND P.status_flg = 'a'
				LEFT JOIN MDS.mdm.Ceding_Company CM ON CONVERT(VARCHAR(250), CM.Code COLLATE DATABASE_DEFAULT) = P.full_nm collate database_default
				LEFT JOIN SRC_TIRS_DB..xrf_country XC  ON XC.country_cd=P.country
				LEFT outer JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds AS sd ON tm.sub_dept_key = sd.sub_dept_key
				LEFT outer join SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings TC on TC.rpt_ofc_cd=ro.rpt_ofc_cd and TC.sub_dept_key=sd.sub_dept_key and ad.und_yr=TC.und_YR
				LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
				LEFT outer join SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
				LEFT OUTER JOIN EDW_STAGING.[dbo].[TIRS_ASLOBCodeMapping] AM  on AM.pro_xol_flg=TM.pro_xol_flg COLLATE Latin1_General_CI_AI   and AM.annl_stmt_ln=aslob.annl_stmt_ln COLLATE Latin1_General_CI_AI
                left join [edw_staging].dbo.TIRS_BranchCodeMapping BM on RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI = BM.[rpt_ofc_nm] 
				LEFT JOIN  DM_DataStandard.[SunGL].[ASLOBMap] A ON A.EdwASLOBCode=AM.aslob COLLATE DATABASE_DEFAULT
				LEFT JOIN DM_DataStandard.TIRS.LEGALENTITY L ON ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT =L.rpt_ofc_nm

				LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on	solII.source='TIRS' and  solII.assumed_or_direct = 'Assumed'
						and isnull(solII.branch_name,'') collate Latin1_General_CI_AI =				isnull(RO.rpt_ofc_nm,'') 
						and isnull(solII.product_group_name,'')collate Latin1_General_CI_AI =		isnull(sd.division_nm,'') 
						and isnull(solII.product_department_name,'') collate Latin1_General_CI_AI =	isnull(sd.dept_nm,'') 
						and isnull(solII.sub_product,'')  collate Latin1_General_CI_AI=				isnull(Sd.sub_dept_nm,'') 
						and isnull(solII.lob_name,'')collate Latin1_General_CI_AI=					isnull(lob.desc_txt,'') 
						and isnull(solII.prorata_or_xol,'') collate Latin1_General_CI_AI=			isnull(case when TM.pro_xol_flg ='X' then 'XOL' else 'Pro Rata' END ,'')  
						and isnull(solII.treaty_or_fav,'') collate Latin1_General_CI_AI =			isnull(CASE WHEN TM.trty_or_fac_flg='F' then 'FAC' else 'Treaty' end ,'') 
						and isnull(solII.property_or_casualty,'') collate Latin1_General_CI_AI=  	isnull(case when sd.division_nm like '%property%' then 'PROPERTY' when sd.division_nm like '%marine%' then 'PROPERTY'  else 'CASUALTY' END,'')
						and isnull(solII.is_lloyds,'')collate Latin1_General_CI_AI= isnull(case when  RO.rpt_ofc_nm like '%lloyd%' then 'Lloyds' else 'Non-Lloyds' end,'')
						and isnull(solII.transaction_ASLOB_code,'')collate Latin1_General_CI_AI= isnull(aslob.annl_stmt_ln,'') 
						AND COALESCE(solII.InceptionFrom, tm.inception_dt, '1 Jan 1900') <= COALESCE(tm.inception_dt, '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, tm.inception_dt, '1 Jan 1900') >= COALESCE(tm.inception_dt, '1 Jan 1900')
				LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup SOLII_L ON SOLII_L.solvency_II_regulatory_key=solII.solvency_II_regulatory_key
				OUTER APPLY ( SELECT TOP 1 * FROM  DM_DataStandard.TIRS.l02_L03_mapping LMAP WHERE 1=1
					AND ISNULL(NULLIF(CAST( LMAP.rpt_ofc_nm		AS VARCHAR(100)),'%') ,ISNULL( ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,''))				 = ISNULL(ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,'')
					AND ISNULL(NULLIF(CAST( LMAP.DIV_NAME		AS VARCHAR(100)),'%') ,ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT ,''))				 = ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT,'')
					AND ISNULL(NULLIF(CAST( LMAP.DEPT_NAME		AS VARCHAR(100)),'%') ,ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT ,''))					 = ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT,'')
					AND ISNULL(NULLIF(CAST( LMAP.SUB_DEPT_NAME  AS VARCHAR(100)),'%') ,ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,''))				 = ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,'')
					AND ISNULL(NULLIF(CAST( LMAP.YearOfAccount  AS VARCHAR(100)),'%') ,ISNULL(cast (tm.und_yr COLLATE DATABASE_DEFAULT AS char(4))  ,'')) = ISNULL(cast (tm.und_yr COLLATE DATABASE_DEFAULT as char(4)) ,'')
					AND ISNULL(NULLIF(CAST( LMAP.t9			    AS VARCHAR(100)),'%') ,ISNULL(sd.pro_cas_flg  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(sd.pro_cas_flg COLLATE DATABASE_DEFAULT,'')
					AND ISNULL(NULLIF(CAST( LMAP.PolicySource   AS VARCHAR(100)),'%') ,'TIRS')															 ='TIRS'
					ORDER BY Priority_Key DESC 
				) LMAP
			WHERE ad.status_flg  = 'P' 		AND ad.reg_dt IS NOT null

		
			union 

			SELECT DISTINCT 
			RTRIM(LTRIM(CAST (tm.trty_no as char(5)) 
			+ cast (tm.und_yr as char(4))))									COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			RTRIM(LTRIM(lob.desc_txt))										COLLATE Latin1_General_CI_AI	as TIRS_LOB_NAME,
			RTRIM(LTRIM(AM.ASLOB))											COLLATE Latin1_General_CI_AI	AS ASLOB,
			RTRIM(LTRIM(ro.rpt_ofc_nm))										COLLATE Latin1_General_CI_AI	as RPT_OFF_NAME,
			RTRIM(LTRIM(sd.division_nm))									COLLATE Latin1_General_CI_AI	as DIV_NAME,
			RTRIM(LTRIM(sd.dept_nm))										COLLATE Latin1_General_CI_AI	as DEPT_NAME,
			RTRIM(LTRIM(SD.sub_dept_nm))									COLLATE Latin1_General_CI_AI	as SUB_DEPT_NAME,		
			RTRIM(LTRIM(tm.clm_rpt_flg))									COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
			tm.remit_days,
			ISNULL(RTRIM(LTRIM(tm.assumed_ceded_flg)),'')					COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
			ISNULL(RTRIM(LTRIM(tm.icp_ceded_flg)),'')						COLLATE Latin1_General_CI_AI	as icp_ceded_flg,
			RTRIM(LTRIM(t2_code))											COLLATE Latin1_General_CI_AI	as t2_code,
			RTRIM(LTRIM(isnull(bm.BranchCode,'')))							COLLATE Latin1_General_CI_AI	as t7_code,
			RTRIM(LTRIM(SD.[pro_cas_flg])) 									COLLATE Latin1_General_CI_AI	as T9_code,
			isnull(convert(varchar(10),tm.offshore_onshore_cd), 'Uncoded')	COLLATE Latin1_General_CI_AI	as T8_code,
			MBU=L.MBU COLLATE Latin1_General_CI_AI,
			 l01=L.l1 COLLATE Latin1_General_CI_AI,
			 L02=lmap.l02 COLLATE Latin1_General_CI_AI,
			 L03=lmap.l03 COLLATE Latin1_General_CI_AI,
			 L06=l.l6 COLLATE Latin1_General_CI_AI,
			 l07= (SOLII_L.Fairfax_LOB_LCode + ISNULL(CONVERT(VARCHAR(250), CM.FairFaxAbbrv_Code COLLATE DATABASE_DEFAULT) ,'ZZZ'))   COLLATE Latin1_General_CI_AI	,
			 L10= 
				CASE 
					WHEN ro.rpt_ofc_nm IN ('Miami','NY Treaty','NY Fac') then A.ASLOBCode 
					--WHEN ro.rpt_ofc_nm IN ('Labuan')    AND tm.offshore_onshore_cd='SGTF' then 'MYTF'  
					--WHEN ro.rpt_ofc_nm IN ('Labuan')    AND tm.offshore_onshore_cd='OFSG' then 'OFGTF'
					--WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='SGTF' then 'SGTF'  
					--WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='OFSG' then 'OFGTF'
					WHEN ro.rpt_ofc_nm IN ('Labuan')   then 'MIF'
					WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='SGTF' then 'SIF'  
					WHEN ro.rpt_ofc_nm IN ('Singapore') AND tm.offshore_onshore_cd='OFSG' then 'OIF'
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd='SGTF' then  cast (TM.und_yr as char(4))+'SGTF'  
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd='OFSG' then  cast (TM.und_yr as char(4))+'OFGTF'
					WHEN ro.rpt_ofc_nm IN ('Lloyds','Lloyds China') AND tm.offshore_onshore_cd IS null then  cast (TM.und_yr as char(4))
					WHEN ro.rpt_ofc_nm IN ('Miami Lloyds Coverholder')  then  cast (TM.und_yr as char(4)) 
					ELSE ''
				END 
				+
				CASE
					WHEN  ro.rpt_ofc_nm IN ('Labuan') AND XC.desc_txt IN ('Malaysia') THEN 'M'
					WHEN  ro.rpt_ofc_nm IN ('Singapore','Labuan') AND XC.desc_txt IN ('BRUNEI', 'CAMBODIA', 'INDONESIA', 'LAOS', 'Malaysia','MYANMAR', 'PHILIPPINE ISLANDS', 'THAILAND', 'VIETNAM (NORTH)')  THEN 'A'
					WHEN  ro.rpt_ofc_nm IN ('Singapore')  AND  XC.desc_txt IN ('Singapore') THEN 'S'
					WHEN  ro.rpt_ofc_nm IN ('Singapore','Labuan') THEN 'O'
					ELSE ''
				END
				+
				CASE 
					WHEN RO.rpt_ofc_nm IN ('Singapore','Labuan') THEN 
					SOLII_L.mas_CLASS
					ELSE ''
				END	COLLATE Latin1_General_CI_AI
			,RPTCURR1_CD=L.RPT_CURR_CODE_1 COLLATE Latin1_General_CI_AI
			,RPTCURR2_CD=L.RPT_CURR_CODE_2 COLLATE Latin1_General_CI_AI
			,GD1='TIRS' COLLATE Latin1_General_CI_AI
			,solII.solvency_II_regulatory_key
			FROM src_tirs_db.dbo.claim
			inner JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
			LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
			LEFT JOIN 
                        SRC_TIRS_DB.dbo.vw_producer P ON 
					 P.prod_key = tm.ceding_co_key
				   AND p.prod_br_key=TM.ceding_co_br_key
				   AND P.status_flg = 'a'
			LEFT JOIN MDS.mdm.Ceding_Company CM ON CONVERT(VARCHAR(250), CM.Code COLLATE DATABASE_DEFAULT) =P.full_nm collate database_default
			LEFT JOIN SRC_TIRS_DB..xrf_country XC  ON XC.country_cd=P.country
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = claim.lob_key 
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
			LEFT OUTER JOIN EDW_STAGING.[dbo].[TIRS_ASLOBCodeMapping] AM  on AM.pro_xol_flg=TM.pro_xol_flg COLLATE Latin1_General_CI_AI   and AM.annl_stmt_ln=aslob.annl_stmt_ln COLLATE Latin1_General_CI_AI
			LEFT outer JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds AS sd ON tm.sub_dept_key = sd.sub_dept_key
			left outer join SRC_TIRS_DB.dbo.xrf_rpt_ofc ro on  claim.rpt_ofc_cd = ro.rpt_ofc_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings TC on TC.rpt_ofc_cd=ro.rpt_ofc_cd and TC.sub_dept_key=sd.sub_dept_key and TC.und_yr=tm.und_YR
			left join [edw_staging].dbo.TIRS_BranchCodeMapping BM on RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI = BM.[rpt_ofc_nm] 
			LEFT JOIN  DM_DataStandard.[SunGL].[ASLOBMap] A ON A.EdwASLOBCode=AM.aslob COLLATE DATABASE_DEFAULT
			LEFT JOIN DM_DataStandard.TIRS.LEGALENTITY L ON ro.rpt_ofc_nm =L.rpt_ofc_nm  COLLATE DATABASE_DEFAULT 
				LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on	solII.source='TIRS' and  solII.assumed_or_direct = 'Assumed'
						and isnull(solII.branch_name,'') collate Latin1_General_CI_AI =				isnull(RO.rpt_ofc_nm,'') 
						and isnull(solII.product_group_name,'')collate Latin1_General_CI_AI =		isnull(sd.division_nm,'') 
						and isnull(solII.product_department_name,'') collate Latin1_General_CI_AI =	isnull(sd.dept_nm,'') 
						and isnull(solII.sub_product,'')  collate Latin1_General_CI_AI=				isnull(Sd.sub_dept_nm,'') 
						and isnull(solII.lob_name,'')collate Latin1_General_CI_AI=					isnull(lob.desc_txt,'') 
						and isnull(solII.prorata_or_xol,'') collate Latin1_General_CI_AI=			isnull(case when TM.pro_xol_flg ='X' then 'XOL' else 'Pro Rata' END ,'')  
						and isnull(solII.treaty_or_fav,'') collate Latin1_General_CI_AI =			isnull(CASE WHEN TM.trty_or_fac_flg='F' then 'FAC' else 'Treaty' end ,'') 
						and isnull(solII.property_or_casualty,'') collate Latin1_General_CI_AI=  	isnull(case when sd.division_nm like '%property%' then 'PROPERTY' when sd.division_nm like '%marine%' then 'PROPERTY'  else 'CASUALTY' END,'')
						and isnull(solII.is_lloyds,'')collate Latin1_General_CI_AI= isnull(case when  RO.rpt_ofc_nm like '%lloyd%' then 'Lloyds' else 'Non-Lloyds' end,'')
						and isnull(solII.transaction_ASLOB_code,'')collate Latin1_General_CI_AI= isnull(aslob.annl_stmt_ln,'') 
						AND COALESCE(solII.InceptionFrom, tm.inception_dt, '1 Jan 1900') <= COALESCE(tm.inception_dt, '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, tm.inception_dt, '1 Jan 1900') >= COALESCE(tm.inception_dt, '1 Jan 1900')
				LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup SOLII_L ON SOLII_L.solvency_II_regulatory_key=solII.solvency_II_regulatory_key


			OUTER APPLY ( SELECT TOP 1 * FROM  DM_DataStandard.TIRS.l02_L03_mapping LMAP WHERE 1=1
			AND ISNULL(NULLIF(CAST( LMAP.rpt_ofc_nm		AS VARCHAR(100)),'%') ,ISNULL( ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,''))				 = ISNULL(ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( LMAP.DIV_NAME		AS VARCHAR(100)),'%') ,ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT ,''))				 = ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( LMAP.DEPT_NAME		AS VARCHAR(100)),'%') ,ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT ,''))					 = ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( LMAP.SUB_DEPT_NAME  AS VARCHAR(100)),'%') ,ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,''))				 = ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( LMAP.YearOfAccount  AS VARCHAR(100)),'%') ,ISNULL(cast (tm.und_yr COLLATE DATABASE_DEFAULT AS char(4))  ,'')) = ISNULL(cast (tm.und_yr COLLATE DATABASE_DEFAULT as char(4)) ,'')
			AND ISNULL(NULLIF(CAST( LMAP.t9			    AS VARCHAR(100)),'%') ,ISNULL(sd.pro_cas_flg  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(sd.pro_cas_flg COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( LMAP.PolicySource   AS VARCHAR(100)),'%') ,'TIRS')															 ='TIRS'
			ORDER BY Priority_Key DESC 
			) LMAP
			WHERE cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime)		IS NOT null
			)a

			UPDATE tcodes
			SET
				L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ')
			FROM
				#T_Codes tcodes
				LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup sol2Lookup
					ON tcodes.solvency_II_regulatory_key=sol2Lookup.solvency_II_regulatory_key
				LEFT JOIN  MDS.mdm.Solvency_Class Sol2Map
					ON sol2Lookup.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]= CONVERT(VARCHAR(250), Sol2Map.[Eiopa Line of Business] COLLATE DATABASE_DEFAULT) AND Sol2Map.VersionFlag='Current'
			WHERE
				tcodes.MBU='EUC'


			INSERT INTO #T ([Contract_NBR], [lob_name], aslob,  [RPT_OFF_NAME], [DIV_NAME], [DEPT_NAME],	[SUB_DEPT_NAME], [CLMS_PROCSS_CLM_DEPT], [remit_days], [icp_ceded_flg], [T2_CODE],  [T8_CODE]	,[T7_CODE],[T9_CODE],[MBU],[L01],[L02],[L03],[L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],solvency_II_regulatory_key, RowIsCurrent		 , [START_DATE], [END_DATE]				)
			 Select		    [Contract_NBR], [lob_name], aslob,  [RPT_OFF_NAME], [DIV_NAME], [DEPT_NAME],	[SUB_DEPT_NAME], [CLMS_PROCSS_CLM_DEPT], [remit_days], [icp_ceded_flg], [T2_CODE],  [T8_CODE]	,[T7_CODE],[T9_CODE],[MBU],[L01],[L02],[L03],[L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],solvency_II_regulatory_key, 'Y' as RowIsCurrent  , [START_DATE], '12/31/9999' as [END_DATE]  
			  From   (
					Merge  EDW_PREPROD.dbo.T_Code_History AS Target
					  USING  #T_Codes as Source
					  ON     Target.[Contract_NBR]	= Source.[CONTRACT_NBR]
						and  Target.lob_NAME		= Source.LOB_name
						 --and Target.[RPT_OFF_NAME]	= Source.[RPT_OFF_NAME]
						 --and Target.[DIV_NAME]		= Source.[DIV_NAME]
						 --and Target.[DEPT_NAME]		= Source.[DEPT_NAME]
						 --and Target.[SUB_DEPT_NAME] = Source.[SUB_DEPT_NAME]
					  WHEN NOT MATCHED BY TARGET
					  THEN
						INSERT (	   [Contract_NBR],	 [lob_name],		 aslob,				[RPT_OFF_NAME]			,  [DIV_NAME]			,[DEPT_NAME]			,[SUB_DEPT_NAME]			,CLMS_PROCSS_CLM_DEPT			,[remit_days], [ICP_CEDED_FLG]	,[T2_CODE]			,[T7_CODE]			,[T9_CODE]			,[T8_CODE]			,[MBU]			,[L01]			,[L02]			,[L03]			,[L06]			,[l07]			,[L10]			,[GD1]			,[RPTCURR1_CD]			,[RPTCURR2_CD]			,solvency_II_regulatory_key,	[RowIsCurrent]		,[START_DATE]	, [END_DATE])
						Values (Source.[Contract_NBR],	 Source.[lob_name],  Source.aslob,		Source.[RPT_OFF_NAME]	, Source.[DIV_NAME]		, Source.[DEPT_NAME]	,Source.[SUB_DEPT_NAME]		,Source.CLMS_PROCSS_CLM_DEPT	,[remit_days], [icp_ceded_flg]	,Source.t2_code		,Source.t7_code		,Source.t9_code		,Source.t8_code		,Source.[MBU]	,Source.[L01]	,Source.[L02]	,Source.[L03]	,Source.[L06]	,Source.[l07]	,Source.[L10]	,Source.[GD1]	,Source.[RPTCURR1_CD]	,Source.[RPTCURR2_CD]	,Source.solvency_II_regulatory_key,	'Y'				,@vdt_data_datetime		, '12/31/9999')
					  WHEN MATCHED AND Target.RowIsCurrent = 'Y' 
					  and EXISTS
							 (SELECT Source.[Contract_NBR],	Source.[lob_name], Source.aslob,  Source.[RPT_OFF_NAME]	,Source.[DIV_NAME]		,Source.[DEPT_NAME]	,Source.[SUB_DEPT_NAME]	,Source.CLMS_PROCSS_CLM_DEPT	,Source.remit_days,	Source.[icp_ceded_flg]	,Source.t2_code		,Source.t7_code		,Source.t8_code   ,Source.t9_code	,Source.[MBU]	,Source.[L01]	,Source.[L02]	,Source.[L03]	,Source.[L06]	,Source.[L07]	,Source.[L10]	,Source.[GD1]	,Source.[RPTCURR1_CD]	,Source.[RPTCURR2_CD]	,source.solvency_II_regulatory_key
							  EXCEPT
							  SELECT Target.[Contract_NBR], Target.[lob_name], Target.aslob,  Target.[RPT_OFF_NAME]	,Target.[DIV_NAME]		,Target.[DEPT_NAME]	,Target.[SUB_DEPT_NAME]	,Target.CLMS_PROCSS_CLM_DEPT	,Target.remit_days, Target.[icp_ceded_flg]	,Target.[T2_CODE]	,Target.[T7_CODE]	,Target.[T8_CODE] ,Target.[T9_CODE]	,Target.[MBU]	,Target.[L01]	,Target.[L02]	,Target.[L03]	,Target.[L06]	,Target.[L07]	,Target.[L10]	,Target.[GD1]	,Target.[RPTCURR1_CD]	,Target.[RPTCURR2_CD]	,Target.solvency_II_regulatory_key)
					  THEN 
						UPDATE SET RowIsCurrent = 'N', Target.end_date =  @vdt_data_datetime, Target.[UpdateDatetime] = GETDATE()
					   Output $ACTION ActionOut,Source.[Contract_NBR],  Source.[lob_name], Source.aslob,  Source.[RPT_OFF_NAME]	, Source.[DIV_NAME]	, Source.[DEPT_NAME]	, Source.[SUB_DEPT_NAME]	,Source.CLMS_PROCSS_CLM_DEPT ,Source.remit_days, Source.[icp_ceded_flg],	Source.t2_code		,Source.t7_code	,Source.t8_code	,Source.t9_code,Source.[MBU],Source.[L01],Source.[L02],Source.[L03],Source.[L06],Source.[L07],Source.[L10],Source.[GD1],Source.[RPTCURR1_CD],Source.[RPTCURR2_CD], source.solvency_II_regulatory_key, @vdt_data_datetime as  start_date
		  
					   ) AS MergeOut
			  WHERE  MergeOut.ActionOut = 'UPDATE'
			  ;
  

			INSERT INTO EDW_PREPROD.[dbo].[T_Code_History]
           (	
			    [Contract_NBR]
			   ,[RPT_OFF_NAME]
			   ,[DIV_NAME]
			   ,[DEPT_NAME]
			   ,[SUB_DEPT_NAME]
			   ,[T2_CODE]
			   ,[T7_CODE]
			   ,[T9_CODE]
			   ,[RowIsCurrent]
			   ,[START_DATE]
			   ,[END_DATE]
			   ,[T8_CODE]
			   ,[ASLOB]
			   ,[lob_name]
			   ,[CLMS_PROCSS_CLM_DEPT]
			   ,[remit_days]
			   ,[icp_ceded_flg]
			   ,[MBU]
			   ,[L01]
			   ,[L02]
			   ,[L03]
			   ,[L06]
			   ,[L07]
			   ,[L10]
			   ,[GD1]
			   ,[RPTCURR1_CD]
			   ,[RPTCURR2_CD]
			   ,solvency_II_regulatory_key
			   ,[InsertDatetime]
		   )
			  Select 
				[Contract_NBR]  ,
				[RPT_OFF_NAME]	,
				[DIV_NAME]		,
				[DEPT_NAME]		,
				[SUB_DEPT_NAME]		  ,
				[T2_CODE]		,
				[T7_CODE]		,
				[T9_CODE]		,
				[RowIsCurrent]	,
				[START_DATE]	,
				[END_DATE]		,
				[T8_CODE]		,
				ASLOB			,
				lob_name		,
				[CLMS_PROCSS_CLM_DEPT]
			   ,[remit_days]
			   ,[icp_ceded_flg]
			   ,[MBU]
			   ,[L01]
			   ,[L02]
			   ,[L03]
			   ,[L06]
			   ,[L07]
			   ,[L10]
			   ,[GD1]
			   ,[RPTCURR1_CD]
			   ,[RPTCURR2_CD]
			   ,solvency_II_regulatory_key
			   ,GETDATE()
				from #T;

 				DROP TABLE #T
				DROP TABLE #T_Codes

				--- Set new contracts to start date of min date for premium, this resolves issues where contracts are missing T Codes because of the date they were entered
						;WITH accounting_periods AS (
		
					SELECT P2.accounting_period_date AS reg_date, ISNULL(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date AS Accounting_End_Date 
					 FROM Insight.dbo.accounting_periods P2 LEFT JOIN
					Insight.dbo.accounting_periods P1 ON P2.accounting_period_key =P1.accounting_period_key+1

				)
	
				 ,a AS (
					SELECT a.CONTRACT_NBR--, a.LOB_NAME
					, MIN(a.reg_Date) AS reg_date
						 FROM (					
							 SELECT
							RTRIM(LTRIM(CAST (ad.trty_no AS CHAR(5)) + CAST (ad.und_yr AS CHAR(4))))COLLATE Latin1_General_CI_AI	AS CONTRACT_NBR,
						--	RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	AS LOB_NAME,
							MIN(ad.reg_dt) AS reg_Date
								FROM  				
							src_tirs_db.dbo.acct_byline ab
							INNER JOIN SRC_TIRS_DB.dbo.acct_doc ad ON ab.doc_key = ad.doc_key
							inner JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
							GROUP BY 
										RTRIM(LTRIM(CAST (ad.trty_no AS CHAR(5)) + CAST (ad.und_yr AS CHAR(4))))COLLATE Latin1_General_CI_AI	,
							RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	
							UNION 
							SELECT
							RTRIM(LTRIM(CAST (tm.trty_no as char(5)) + cast (tm.und_yr as char(4))))	COLLATE Latin1_General_CI_AI		as CONTRACT_NBR,
						--	RTRIM(LTRIM(lob.desc_txt))									COLLATE Latin1_General_CI_AI						as TIRS_LOB_NAME,				
							MIN(CAST(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime))			 	as REG_DATE

							FROM src_tirs_db.dbo.claim
							inner JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
							inner JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
							inner JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = claim.lob_key 
							--WHERE RTRIM(LTRIM(CAST (tm.trty_no as char(5)) + cast (tm.und_yr as char(4))))	='139532011'
							GROUP BY		RTRIM(LTRIM(CAST (tm.trty_no as char(5)) + cast (tm.und_yr as char(4))))	COLLATE Latin1_General_CI_AI		,
							RTRIM(LTRIM(lob.desc_txt))									COLLATE Latin1_General_CI_AI		
							) a GROUP BY a.CONTRACT_NBR--, a.LOB_NAME
			)
		
                , B AS (
				SELECT a.*, p.Accounting_Start_Date FROM A LEFT JOIN accounting_periods P ON P.reg_date=a.reg_Date


				)

				UPDATE EDW_PREPROD.dbo.T_CODE_HISTORY 
				SET		START_DATE=b.Accounting_Start_Date,
						UpdateDatetime = GETDATE()
				FROM EDW_PREPROD.dbo.T_CODE_HISTORY  T
				LEFT JOIN b ON t.Contract_NBR=b.CONTRACT_NBR --AND t.lob_name=b.LOB_NAME
				where 1=1 
				AND EXISTS 
				(
				SELECT contract_NBR FROM EDW_PREPROD.dbo.T_CODE_HISTORY  H 
				where T.contract_NBr=H.contract_NBR
				and T.lob_name=H.lob_name
				group by Contract_NBR, lob_name 
				having count(1) = 1 
				) 
				and start_date <> b.Accounting_Start_Date
				and END_DATE='9999-12-31 00:00:00.000';
				
				--DELETE FROM EDW_PREPROD.dbo.T_CODE_HISTORY  WHERE id IN (
				--SELECT ID FROM EDW_PREPROD.dbo.T_CODE_HISTORY  T WHERE NOT EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
				--													AND NOT  exists (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
				--													AND NOT  exists (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_INFORMATIONAL U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
				--);

			---- Logic to Keep track of history for Participants and CessionPercent EDW_PREPROD.dbo.TIRS_PARTICIPANT_HISTORY


				SELECT	CONVERT(VARCHAR(10), tm.trty_no) + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI CONTRACT_NBR ,
						tp.brkr_br_key as Broker_Key,
						brkr.full_nm COLLATE Latin1_General_CI_AI BrokerCompany  ,
						tp.participant_br_key as Participant_Key,
						vp.full_nm  COLLATE Latin1_General_CI_AI Participant  ,
						tp.participant_pct CessionPercent,
						CONVERT(VARCHAR(10), 'ZZZ') COLLATE Latin1_General_CI_AI [FFHID],
						CONVERT(VARCHAR(10), 'ZZZ') COLLATE Latin1_General_CI_AI [FairfaxAbbrv]
				INTO	#TIRS_PARTICIPANT_HISTORY
				FROM    SRC_TIRS_DB.dbo.trty_participant tp
                JOIN	SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tp.trty_key
                JOIN	SRC_TIRS_DB.dbo.vw_producer vp ON vp.prod_br_key = tp.participant_br_key
                JOIN	SRC_TIRS_DB.dbo.vw_producer brkr ON brkr.prod_br_key = tp.brkr_br_key				 	
				UNION ALL  
				SELECT	CONVERT(VARCHAR(10), tm.trty_no) + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI CONTRACT_NBR,
						tp.brkr_br_key as Broker_Key,
						brkr.full_nm COLLATE Latin1_General_CI_AI BrokerCompany,
						tp.participant_br_key as Participant_Key,
						vp.full_nm  COLLATE Latin1_General_CI_AI Participant,
						tp.participant_pct CessionPercent,
						CONVERT(VARCHAR(10), 'ZZZ') COLLATE Latin1_General_CI_AI [FFHID],
						CONVERT(VARCHAR(10), 'ZZZ') COLLATE Latin1_General_CI_AI [FairfaxAbbrv]
				FROM    SRC_TIRS_DB.dbo.trty_participant tp
				JOIN	SRC_TIRS_DB.dbo.trty_ceded tc ON tc.ceded_trty_key = tp.trty_key
				JOIN	SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tc.trty_key
				JOIN	SRC_TIRS_DB.dbo.trty_master tmc ON tmc.trty_key = tc.ceded_trty_key
				JOIN	SRC_TIRS_DB.dbo.vw_producer vp ON vp.prod_br_key = tp.participant_br_key
				JOIN	SRC_TIRS_DB.dbo.vw_producer brkr ON brkr.prod_br_key = tp.brkr_br_key
				WHERE	tmc.pro_xol_flg = 'P'
		
				UPDATE	tph
				SET		CessionPercent = (tph.CessionPercent/agg.TotalCessionPercent)*100
				FROM	#TIRS_PARTICIPANT_HISTORY tph
				JOIN	(
							SELECT CONTRACT_NBR, SUM(CessionPercent) TotalCessionPercent
							FROM	#TIRS_PARTICIPANT_HISTORY tph
							GROUP BY CONTRACT_NBR
						) agg ON agg.CONTRACT_NBR = tph.CONTRACT_NBR

				UPDATE	tph
				SET		tph.[FFHID] = ISNULL(p.[FFHID], 'ZZZ') COLLATE Latin1_General_CI_AI,
						tph.[FairfaxAbbrv] = ISNULL(pg.[FairFaxAbbrv_Code], 'ZZZ') COLLATE Latin1_General_CI_AI 
				FROM	#TIRS_PARTICIPANT_HISTORY tph
				LEFT JOIN	[MDS].[mdm].[Participant] p ON p.[Code] = CONVERT(NVARCHAR(250), tph.[Participant_Key])
				LEFT JOIN	[MDS].[mdm].[Participant_Groups] pg ON p.[Participant Group_ID] = pg.[ID]
					 
			CREATE TABLE #T2 (
				[Contract_NBR]	varchar		(100)	COLLATE Latin1_General_CI_AI NULL,
				Broker_Key		int,
				BrokerCompany	varchar		(255)	COLLATE Latin1_General_CI_AI NULL,
				Participant_Key int,
				Participant		varchar		(255)	COLLATE Latin1_General_CI_AI NULL,
				CessionPercent	float,
				[RowIsCurrent]	char		(1)		COLLATE Latin1_General_CI_AI NULL,
				[START_DATE]	datetime										 NULL,
				[END_DATE]		datetime										 NULL,
				[FFHID]			varchar		(255)	COLLATE Latin1_General_CI_AI NULL,
				[FairfaxAbbrv]	varchar		(255)	COLLATE Latin1_General_CI_AI NULL
				);
				
			;WITH cteTIRSParticipantHistoryCurrent AS (
					SELECT *
					FROM dbo.TIRS_PARTICIPANT_HISTORY tph
					WHERE tph.END_DATE = '31 Dec 9999'
					)
			INSERT INTO #T2 ([Contract_NBR],Broker_Key,BrokerCompany,Participant_Key,Participant,CessionPercent,[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE]	,[FFHID], [FairfaxAbbrv])

			SELECT		    [Contract_NBR],Broker_Key,BrokerCompany,Participant_Key,Participant,CessionPercent,'Y' as RowIsCurrent  , [START_DATE] , '12/31/9999' as [END_DATE], [FFHID], [FairfaxAbbrv] 
			FROM   (
					MERGE  cteTIRSParticipantHistoryCurrent AS Target
					USING  #TIRS_PARTICIPANT_HISTORY as Source
					  ON     Target.[Contract_NBR]	= Source.[CONTRACT_NBR]
						and  Target.Broker_Key		= Source.Broker_Key
						and  Target.Participant_Key	= Source.Participant_Key
					WHEN NOT MATCHED BY TARGET
						THEN	
							INSERT (	   [Contract_NBR],	Broker_Key		 ,	     BrokerCompany,		   Participant_Key,        Participant,		   CessionPercent		,[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE]		,		[FFHID],	   [FairfaxAbbrv] )
							VALUES (Source.[Contract_NBR],	Source.Broker_Key,Source.BrokerCompany, Source.Participant_Key,	Source.Participant,	Source.CessionPercent		,'Y'				 ,@vdt_data_datetime		, '12/31/9999'	,Source.[FFHID],Source.[FairfaxAbbrv] )
					WHEN NOT MATCHED BY SOURCE
						THEN
							UPDATE  SET RowIsCurrent = 'N', Target.end_date =  @vdt_data_datetime, Target.UpdateDatetime = GETDATE()
					WHEN MATCHED AND Target.RowIsCurrent = 'Y' 
					  and EXISTS
							 (SELECT Source.[Contract_NBR],Source.Broker_Key,	Source.BrokerCompany, Source.Participant_Key, Source.Participant,  Source.CessionPercent,	Source.[FFHID],	Source.[FairfaxAbbrv]  
							  EXCEPT
							  SELECT Target.[Contract_NBR],Target.Broker_Key,   Target.BrokerCompany, Target.Participant_Key, Target.Participant,  Target.CessionPercent,	Target.[FFHID],	Target.[FairfaxAbbrv]  )
						THEN 
							UPDATE SET RowIsCurrent = 'N', Target.end_date =  @vdt_data_datetime, Target.UpdateDatetime = GETDATE()
					OUTPUT $ACTION ActionOut,Source.[Contract_NBR], Source.Broker_key, Source.BrokerCompany, Source.Participant_Key, Source.Participant,  Source.CessionPercent	, @vdt_data_datetime as  start_date, Source.[FFHID], Source.[FairfaxAbbrv]
		  
					   ) AS MergeOut
					WHERE  MergeOut.ActionOut = 'UPDATE' AND NOT [Contract_NBR] IS NULL
				  ;
  
			
				INSERT   EDW_PREPROD.dbo.TIRS_PARTICIPANT_HISTORY 
					(	[Contract_NBR],[Broker_Key],[BrokerCompany],[Participant_Key],[Participant],[CessionPercent],[RowIsCurrent],[START_DATE],[END_DATE],[FFHID],[FairfaxAbbrv],[InsertDatetime])
				SELECT	[Contract_NBR],[Broker_Key],[BrokerCompany],[Participant_Key],[Participant],[CessionPercent],[RowIsCurrent],[START_DATE],[END_DATE],[FFHID],[FairfaxAbbrv],GETDATE() 
				FROM	#T2


				DROP TABLE #T2
				DROP  TABLE #TIRS_PARTICIPANT_HISTORY

				---- Track Claim Cat Code and Accident Year

					SELECT 
					cast (isnull(ct.trans_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as TIRS_CLM_CD, 

					--CAST (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4))	COLLATE Latin1_General_CI_AI						AS AccidentYear,
					IIF(tm.und_YR > YEAR(CLAIM.loss_Dt)
						,RTRIM(LTRIM(cast (tm.und_yr as varchar(4)))) COLLATE Latin1_General_CI_AI
						,CAST (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4))	COLLATE Latin1_General_CI_AI						
					)																												AS AccidentYear,

					--cast(claim.loss_dt as datetime)																					AS ClaimLossDate,			 
					--cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime)					 	as REG_DATE,
					isnull(cast( CAT.cat_key AS varchar(20)),'') 				COLLATE Latin1_General_CI_AI						AS CAT_KEY,
					cast (isnull(CatCode.SunCatCode,'') as varchar(10))			COLLATE Latin1_General_CI_AI						as CatCode, 
					cast (isnull(claim.clm_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as Claim_NBR,
					cc.desc_txt													COLLATE Latin1_General_CI_AI		    			AS claim_type,
					DL4M.L4 AS L04
					INTO #TIRS_CATCODE_HISTORY
					FROM src_tirs_db.dbo.claim
					inner JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
					LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
					LEFT OUTER JOIN src_tirs_db.dbo.xrf_claim_type_cds cc ON claim.claim_type_cd = cc.claim_type_cd 
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = claim.lob_key 
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
					LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_cat CAT on CAT.clm_key=claim.clm_key
					LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON cast(isnull(CAT.cat_key,-9999) as varchar(20))	 = CatCode.EDWCatCode collate DATABASE_DEFAULT
					AND CatCode.PolicySource='TIRS'
					OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),

						IIF(
							tm.und_YR > YEAR(CLAIM.loss_Dt)
							,RTRIM(LTRIM(tm.und_yr )) 
							,YEAR(cast(claim.loss_dt as datetime))					
							)			
					
					) 
						= 
						IIF(
							tm.und_YR > YEAR(CLAIM.loss_Dt)
							,RTRIM(LTRIM(tm.und_yr ))
							,YEAR(cast(claim.loss_dt as datetime))							
							)	
																				AND ISNULL(NULLIF(DL4M.cat_key,'%'),coalesce(	cast(isnull(CAT.cat_key,-9999) as varchar(20)),'') ) = coalesce(	cast(isnull(CAT.cat_key,-9999) as varchar(20)),'')
																				 ORDER BY Priority_Key DESC  ) DL4M
					ORDER BY reg_dt


			CREATE TABLE #T3 (
				TIRS_CLM_CD	varchar(10)	COLLATE Latin1_General_CI_AI NULL,
				AccidentYear CHAR(4) COLLATE Latin1_General_CI_AI NULL,
				--REG_DATE datetime		 NULL,
				CAT_KEY varchar(10)	COLLATE Latin1_General_CI_AI NULL,
				CatCode varchar(10)	COLLATE Latin1_General_CI_AI NULL,
				Claim_NBR varchar(10)	COLLATE Latin1_General_CI_AI NULL,
				Claim_Type VARCHAR(50) 	COLLATE Latin1_General_CI_AI NULL,
				L04		varchar(20)	COLLATE Latin1_General_CI_AI NULL,
				[RowIsCurrent]	char		(1)		COLLATE Latin1_General_CI_AI NULL,
				[START_DATE]	datetime										 NULL,
				[END_DATE]		datetime										 NULL
				);


				
					INSERT INTO #T3 (TIRS_CLM_CD,AccidentYear,CAT_KEY,CatCode,Claim_NBR,Claim_Type,l04,[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE]					)
					 Select		     TIRS_CLM_CD,AccidentYear,CAT_KEY,CatCode,Claim_NBR,Claim_Type,l04,'Y' as RowIsCurrent  , [START_DATE] , '12/31/9999' as [END_DATE]  
			  From   (
					Merge  EDW_PREPROD.dbo.TIRS_CATCODE_HISTORY AS Target
					  USING  #TIRS_CATCODE_HISTORY as Source
					  ON     Target.TIRS_CLM_CD	= Source.TIRS_CLM_CD
					 WHEN NOT MATCHED BY TARGET
					  THEN	
						INSERT (	   TIRS_CLM_CD,		   AccidentYear,		CAT_KEY,		   CatCode,		   Claim_NBR		,Claim_Type			,L04		,[RowIsCurrent]	 ,[START_DATE]  ,[END_DATE]	  )
						Values (Source.TIRS_CLM_CD,	Source.AccidentYear, Source.CAT_KEY,	Source.CatCode,	Source.Claim_NBR		,Source.Claim_Type	,Source.L04	,'Y'				 ,@vdt_data_datetime		, '12/31/9999')
					WHEN MATCHED AND Target.RowIsCurrent = 'Y' 
					  and EXISTS
							 (SELECT Source.TIRS_CLM_CD  ,Source.AccidentYear,	 Source.CAT_KEY, Source.CatCode,  Source.Claim_NBR,  Source.Claim_Type, Source.L04
							  EXCEPT
							  SELECT Target.TIRS_CLM_CD ,Target.AccidentYear,    Target.CAT_KEY, Target.CatCode,  Target.Claim_NBR,  Target.Claim_Type, Target.L04)
					  THEN 
						UPDATE SET RowIsCurrent = 'N', Target.end_date =  @vdt_data_datetime, Target.UpdateDatetime = GETDATE()
					   Output $ACTION ActionOut,Source.TIRS_CLM_CD, Source.AccidentYear, Source.CAT_KEY, Source.CatCode,  Source.Claim_NBR	, Source.Claim_Type,Source.L04, @vdt_data_datetime as  start_date
		  
					   ) AS MergeOut
				  WHERE  MergeOut.ActionOut = 'UPDATE'
				  ;

			
				INSERT   EDW_PREPROD.dbo.TIRS_CATCODE_HISTORY (TIRS_CLM_CD,AccidentYear,CAT_KEY,CatCode,Claim_NBR,Claim_Type,l04,[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE], [UpdateDatetime]					)
				SELECT TIRS_CLM_CD,AccidentYear,CAT_KEY,CatCode,Claim_NBR,Claim_Type, L04 ,[RowIsCurrent],[START_DATE]  ,[END_DATE],GETDATE()		 from #T3


				DROP TABLE #T3
				DROP  TABLE #TIRS_CATCODE_HISTORY

				

				UPDATE EDW_PREPROD.dbo.TIRS_CATCODE_HISTORY 
				set START_DATE='1/1/1900', UpdateDatetime = GETDATE()
				FROM EDW_PREPROD.dbo.TIRS_CATCODE_HISTORY  T
				where 
				exists 
				(
				SELECT 1 FROM EDW_PREPROD.dbo.TIRS_CATCODE_HISTORY  H 
				where T.TIRS_CLM_CD=H.TIRS_CLM_CD
				group by TIRS_CLM_CD
				having count(1) = 1 
				) 
				and start_date <> '1/1/1900'
				and END_DATE='9999-12-31 00:00:00.000';





-- Maintain EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] 


--Get the history of all the changes in the attachment basis field
WITH attachchanges AS (
	SELECT 
	CONVERT(VARCHAR(10),tm.trty_no) + CONVERT(VARCHAR(10),tm.und_yr) AS ContractNumber
		 ,Ta.column_nm
		 ,ts.section_no
		 ,ta.ver_no
		 ,ta.[prev_value] value
		 ,[new_value] Newvalue
		 ,ISNULL(LAG(CONVERT(DATETIME,ta.touch_dt) ) OVER (PARTITION BY CONVERT(VARCHAR(10),tm.trty_no) + CONVERT(VARCHAR(10),tm.und_yr),section_no, ta.column_nm ORDER BY CONVERT(DATETIME,ta.touch_dt)),tm.effective_dt) lastchange
		 ,CONVERT(DATETIME,ta.touch_dt) END_Date
 		 --,Lead(convert(datetime,ta.touch_dt) ) over (PARTITION BY CONVERT(varchar(10),tm.trty_no) + CONVERT(varchar(10),tm.und_yr) ORDER BY convert(datetime,ta.touch_dt)) nextchange
		 ,su.full_name AS ChangeMadeBy
		 , ROW_NUMBER () OVER (PARTITION BY CONVERT(VARCHAR(10),tm.trty_no) + CONVERT(VARCHAR(10),tm.und_yr),section_no,Ta.column_nm ORDER BY ta.touch_dt DESC) AS rownum
	 FROM [SRC_TIRS_DB].[dbo].[trty_audit] ta
	 INNER JOIN SRC_TIRS_DB.dbo.trty_master tm
	 ON tm.trty_key = ta.trty_key
	INNER JOIN SRC_TIRS_DB.dbo.sec_users su
	ON su.employee_key = ta.touch_id
	INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro
	ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
	LEFT JOIN SRC_TIRS_DB.dbo.trty_section ts ON ts.trty_key = tm.trty_key
	AND TS.section_key=TA.table_key
    AND tS.section_no=1
	   WHERE 1=1 
	   AND ta.table_nm NOT IN ('tirsdms') 
	   AND ta.column_nm IN ('attachment_cd','expiration_dt','effective_dt')    
	   AND NOT EXISTS ( SELECT 1 FROM  EDW_PREPROD..TIRS_Contract_Earning_History_Exclusions E WHERE E.contract_NBR=CONVERT(VARCHAR(10),tm.trty_no) + CONVERT(VARCHAR(10),tm.und_yr)COLLATE Latin1_General_CI_AI ) 
)

SELECT * INTO #AB 
FROM (


SELECT ContractNumber,section_no,	column_nm,	value ,	lastchange,	END_Date,	ChangeMadeBy FROM attachchanges WHERE attachchanges.column_nm='attachment_cd'
UNION ALL 
SELECT ContractNumber,section_no,	column_nm,	Newvalue,	END_Date,'1/1/2099',	ChangeMadeBy FROM attachchanges  
WHERE rownum=1 AND  attachchanges.column_nm='attachment_cd'
UNION ALL

 
SELECT ContractNumber,section_no,	column_nm,	value ,	lastchange,	END_Date,	ChangeMadeBy FROM attachchanges WHERE attachchanges.column_nm='expiration_dt'
UNION ALL 
SELECT ContractNumber,section_no,	column_nm,	Newvalue,	END_Date,'1/1/2099',	ChangeMadeBy FROM attachchanges  
WHERE rownum=1 AND  attachchanges.column_nm='expiration_dt'
UNION ALL 


SELECT ContractNumber,section_no,	column_nm,	value ,	lastchange,	END_Date,	ChangeMadeBy FROM attachchanges WHERE attachchanges.column_nm='effective_dt' 
UNION ALL 
SELECT ContractNumber,section_no,	column_nm,	Newvalue,	END_Date,'1/1/2099',	ChangeMadeBy FROM attachchanges  
WHERE rownum=1 AND  attachchanges.column_nm='effective_dt'
)a


SELECT P2.accounting_period_date AS reg_date, ISNULL(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date AS Accounting_End_Date, EOMONTH( P2.accounting_period_date) AS lastdayofmonth 
INTO #D
FROM Insight.dbo.accounting_periods P2 LEFT JOIN
Insight.dbo.accounting_periods P1 ON P2.accounting_period_key =P1.accounting_period_key+1
WHERE p2.accounting_period_close_date <= DATEADD(YEAR,2,EOMONTH(@vdt_data_datetime))



	SELECT  Contract_NBR,	section_no,	reg_date, ATTACH_BASIS_NAME,	effective_dt	,expiration_dt,	Days_Total,	Days_Passed,Earning_Allocation_RT_PCT
		INTO #S 
	 FROM(
	SELECT  Contract_NBR,	section_no,	reg_date, ATTACH_BASIS_NAME,	effective_dt	,expiration_dt,	Days_Total,	Days_Passed,	IIF(Earning_Allocation_RT_PCT <0,1,Earning_Allocation_RT_PCT) AS Earning_Allocation_RT_PCT
	,LAG(IIF(Earning_Allocation_RT_PCT <0,1,Earning_Allocation_RT_PCT) ) OVER (PARTITION BY contract_NBR, section_NO ORDER BY reg_date )  AS priorval 

	 FROM (
			SELECT 
			 CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) COLLATE Latin1_General_CI_AI AS Contract_NBR
			 ,ts.section_no
			 ,xatt.attachment_cd AS ATTACH_BASIS_CD
			 ,ISNULL(AB.value, xatt.desc_txt)  COLLATE Latin1_General_CI_AI ATTACH_BASIS_NAME
			 ,P.reg_date

			 --,ab2.value
			 --,ab3.value
			 ,MIN(IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )  ) OVER(PARTITION BY  CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr)  ) AS min_effective_dt
			 , IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )   AS effective_dt
			 ,ISNULL(CAST(ab2.value AS DATETIME), tm.expiration_dt) AS expiration_dt
			 ,DATEDIFF(DAY,IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )  , ISNULL(CAST(ab2.value AS DATETIME), tm.expiration_dt)) AS Days_Total
			 ,DATEDIFF(DAY, IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) ), P.lastdayofmonth ) AS Days_Passed
			 --,CASE WHEN xatt.desc_txt  ='New/Renewal or Policies Attaching' THEN 
				--ISNULL((1-insight.[dbo].[get_risk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth ))) - LAG(1-insight.[dbo].[get_risk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth ))) OVER(partition BY   CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) ORDER BY P.lastdayofmonth ),(1-insight.[dbo].[get_risk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth )))) 
			 -- ELSE 
				--ISNULL((1-insight.[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth ))) - LAG(1-insight.[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth ))) OVER(partition BY  CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) ORDER BY P.lastdayofmonth ),(1-insight.[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(DAY, effective_dt, expiration_dt), DATEDIFF(DAY,effective_dt, P.lastdayofmonth ))))
			 -- END AS Earning_Allocation_PCT
			 ,
			 CASE WHEN  ISNULL(AB.value, xatt.desc_txt) ='New/Renewal or Policies Attaching' THEN 
				1-insight.[dbo].[get_risk_attaching_uepr_tirs] ( 
					ISNULL(NULLIF( DATEDIFF(DAY,      IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )               , ISNULL(CAST(ab2.value AS DATETIME), tm.expiration_dt)),-1),0)+1
					, DATEDIFF(DAY,  IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )     , P.lastdayofmonth )+1
				)
							  ELSE 
				1-insight.[dbo].[get_nonrisk_attaching_uepr] (DATEDIFF(DAY,   IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )     , ISNULL(CAST(ab2.value AS DATETIME), tm.expiration_dt))
				, DATEDIFF(DAY,  IIF(tm.und_yr > YEAR(ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)), CAST('01/01/'+CAST(tm.und_YR AS CHAR(4)) AS DATETIME) ,  ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt) )     , P.lastdayofmonth )) 
			  END AS Earning_Allocation_RT_PCT
			FROM ( SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY trty_no,und_yr ORDER BY  active_DT desc ) AS rownum FROM SRC_TIRS_DB.dbo.trty_master)a WHERE a.rownum=1  )  TM  -- if two treaties exist in treaty master grab only the most recent
			INNER JOIN SRC_TIRS_DB.dbo.trty_section ts ON ts.trty_key = tm.trty_key
			LEFT JOIN SRC_TIRS_DB.dbo.xrf_attachment_cds xatt ON xatt.attachment_cd = ts.attachment_cd
			LEFT JOIN SRC_TIRS_DB.dbo.xrf_loss_basis xloss ON xloss.loss_basis_cd = ts.loss_basis_cd
			LEFT JOIN SRC_TIRS_DB.dbo.xrf_loss_period xp ON xp.loss_period_cd = ts.loss_period_cd
			CROSS JOIN #D P
			LEFT JOIN #AB AB ON P.Accounting_End_Date > AB.lastchange AND P.Accounting_End_Date < AB.END_Date
			AND CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) =AB.ContractNumber
			AND TS.section_no=AB.section_NO
			AND AB.column_nm='attachment_cd'

			LEFT JOIN #AB AB2 ON P.Accounting_End_Date > AB2.lastchange AND P.Accounting_End_Date < AB2.END_Date
			AND CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) =AB2.ContractNumber
			--AND TS.section_no=AB2.section_NO
			AND AB2.column_nm='expiration_dt'

			LEFT JOIN #AB AB3 ON P.Accounting_End_Date > AB3.lastchange AND P.Accounting_End_Date < AB3.END_Date
			AND CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) =AB3.ContractNumber
			--AND TS.section_no=AB3.section_NO
			AND AB3.column_nm='effective_dt'
			WHERE 1=1
			AND ts.section_no=1
			--AND DATEDIFF(DAY,ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt), P.lastdayofmonth ) > 0
			--AND TM.trty_no='10312' AND TM.und_yr='2002'
			--AND P.reg_date >=ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt)
			--AND TM.trty_no='16476' AND tm.und_yr='2015'
			--AND TM.trty_no='12004' AND tm.und_yr='2014'
			--AND TM.trty_no='16086' AND tm.und_yr='2013'
			--AND DATEDIFF(DAY, ISNULL(CAST(ab3.value AS DATETIME),tm.effective_dt), ISNULL(CAST(ab2.value AS DATETIME), tm.expiration_dt)) >= 0
			) a 
			WHERE 1=1
			AND a.reg_date >=   DATEADD(DAY,1, EOMONTH(a.min_effective_dt, -1))   
			
			) a WHERE 1=1
			AND ISNULL(a.priorval,0) <>1
			AND a.Earning_Allocation_RT_PCT <> 0
			ORDER BY a.reg_date


		DECLARE @CURRENT_REG_DATE DATETIME;

		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #D P 
		where DATEADD(dd, DATEDIFF(dd, 0,@vdt_data_datetime), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1

		DELETE FROM #S
		WHERE 
		[days_total] > 0 AND [days_passed] < 0
		--contract_NBR='100682003'


		-- Cache a list of the contracts in RS_TIRS_CLAIMS to improve performance of the merge statement below
		DROP TABLE IF EXISTS #RS_TIRS_CLAIMS_CONTRACT

		CREATE TABLE #RS_TIRS_CLAIMS_CONTRACT
		(CONTRACT_NBR VARCHAR(20) COLLATE Latin1_General_CI_AI NOT NULL
		,PRIMARY KEY (CONTRACT_NBR)
		)

		INSERT INTO #RS_TIRS_CLAIMS_CONTRACT
			(CONTRACT_NBR
			)
		SELECT DISTINCT CONTRACT_NBR
		FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS


		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''
		WHERE Unmatched_Fields <>'Row was added for Reg Date that is not current: '

		MERGE  EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] as T
		using #S as S
		on (
				T.Contract_NBR   = S.Contract_NBR
				and T.Section_NO = S.section_no
				and T.Reg_Date	  = S.reg_date
		)
		WHEN MATCHED 
		and 
		( 											
				isnull(T.ATTACH_BASIS_NAME,'')			<> isnull(S.ATTACH_BASIS_NAME,'')	
			or  isnull(T.Effective_dt,'')				<> isnull(S.effective_dt,'')	 
			or  isnull(T.Expiration_dt,'')				<> isnull(S.Expiration_dt,'')	
			or  isnull(T.Days_Total,0)					<> isnull(S.Days_Total,0)	
			or  isnull(T.Days_Passed,0)					<> isnull(S.Days_Passed,0)	
			or  isnull(T.Earning_Allocation_RT_PCT,0)	<> isnull(S.Earning_Allocation_RT_PCT,0)
		)
		THEN 
		UPDATE  SET 
		--- if there is no data in RS_TIRS CLAIMS or if the reg date is current or greater then update, otherwise do not update
				 T.ATTACH_BASIS_NAME			= case when  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.ATTACH_BASIS_NAME		 ELSE T.ATTACH_BASIS_NAME end
				,T.Effective_dt					= case WHEN  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.Effective_dt				 ELSE T.Effective_dt end
				,T.Expiration_dt				= case when  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.Expiration_dt			 ELSE T.Expiration_dt end
				,T.Days_Total					= case when  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.Days_Total				 ELSE T.Days_Total end
				,T.Days_Passed					= case when  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.Days_Passed				 ELSE T.Days_Passed end
				,T.Earning_Allocation_RT_PCT	= case when  (S.reg_date >= @CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE S.Contract_NBR=C.contract_NBR)) then S.Earning_Allocation_RT_PCT ELSE T.Earning_Allocation_RT_PCT end
				

				,T.[MATCH_SOURCE_FLAG]	= case when  S.reg_date >= @CURRENT_REG_DATE	then 1							 ELSE 0 end 
			
			---  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,T.[Unmatched_Fields]=    
					  CASE WHEN isnull(T.ATTACH_BASIS_NAME,'')			<> isnull(S.ATTACH_BASIS_NAME,'')			THEN					 'ATTACH_BASIS_NAME:'			+ isnull(T.ATTACH_BASIS_NAME,'')								+ ' -> '  +  isnull(S.ATTACH_BASIS_NAME,'')	 ELSE ''  END
					+ CASE WHEN isnull(T.Effective_dt,'')				<> isnull(S.Effective_dt,'')				THEN  CHAR(13)+CHAR(10)+ 'Effective_dt:'				+ CONVERT(nvarchar(30), T.Effective_dt, 101)					+ ' -> '  +  CONVERT(nvarchar(30), S.Effective_dt, 101) ELSE ''  END
					+ CASE WHEN isnull(T.Expiration_dt,'')				<> isnull(S.Expiration_dt,'')				THEN  CHAR(13)+CHAR(10)+ 'Expiration_dt:'				+ CONVERT(nvarchar(30), T.Expiration_dt, 101)					+ ' -> '  +  CONVERT(nvarchar(30), S.Expiration_dt, 101) ELSE ''  END
					+ CASE WHEN isnull(T.Days_Total,'')					<> isnull(S.Days_Total,'')					THEN  CHAR(13)+CHAR(10)+ 'Days_Total:'					+ convert(varchar, isnull(T.Days_Total,0), 1)					+ ' -> '  +  convert(varchar, isnull(S.Days_Total,0), 1)	ELSE ''   END
					+ CASE WHEN isnull(T.Days_Passed,0)					<> isnull(S.Days_Passed,0)					THEN  CHAR(13)+CHAR(10)+ 'Days_Passed:'					+ convert(varchar, isnull(T.Days_Passed,0), 1)					+ ' -> '  +  convert(varchar, isnull(S.Days_Passed,0), 1)	ELSE ''   END
					+ CASE WHEN isnull(T.Earning_Allocation_RT_PCT,0)	<> isnull(S.Earning_Allocation_RT_PCT,0)	THEN  CHAR(13)+CHAR(10)+ 'Earning_Allocation_RT_PCT:'	+ convert(varchar, isnull(T.Earning_Allocation_RT_PCT,0), 1)	+ ' -> '  +  convert(varchar, isnull(S.Earning_Allocation_RT_PCT,0), 1)		ELSE ''   END
				,T.[UpdateDatetime] = GETDATE()
			-- DELETE if no longer in source and does not exist in RS_TIRS_CLAIMS or equal to the reg_date or greater than reg date
		WHEN NOT MATCHED BY SOURCE AND (T.Reg_Date >=@CURRENT_REG_DATE OR NOT EXISTS (SELECT 1 FROM #RS_TIRS_CLAIMS_CONTRACT C WHERE T.Contract_NBR=C.contract_NBR) )
			THEN DELETE 
		WHEN NOT MATCHED BY SOURCE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	=0,
							T.[Unmatched_Fields]	= 'Row no longer exists in source',
							T.[UpdateDatetime] = GETDATE()	
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT (  Contract_NBR ,  Section_NO  ,  Reg_Date  ,  ATTACH_BASIS_NAME ,  Effective_dt,   Expiration_dt,  Days_Total,  Days_Passed,  Earning_Allocation_RT_PCT,  [MATCH_SOURCE_FLAG]												,  [Unmatched_Fields]  )
			 VALUES (S.Contract_NBR ,S.Section_NO  ,S.Reg_Date  ,S.ATTACH_BASIS_NAME ,S.Effective_Dt, S.Expiration_dt,S.Days_Total,S.Days_Passed,S.Earning_Allocation_RT_PCT,  case when  S.reg_date >=  @CURRENT_REG_DATE then 1 else 0 end		,  case when  S.reg_date >=  @CURRENT_REG_DATE then '' else 'Row was added for Reg Date that is not current: '+ CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) end );
	


	DROP TABLE #AB
	DROP TABLE #S
	DROP TABLE #D

	
	/*MAS 02142024 - removed ISK from the list since it's now being populated by Genius*/							
	INSERT INTO AW_SRC.static_data.LOOKUP_GENIUS_CURRENCYRATES
			(	
				ExchangeRateDate,
				CurrencyCode,
				ExchangeRate,
				CurrencyDescription,
				ISOCode,
				JoinMonth
			)
	SELECT	FORMAT( DATEADD(MONTH,-1, K1PERIOD_OF_TIME) , 'yyyy/MM', 'en-US' ) ExchangeRateDate, 
			K1CURRENCY_CODE CurrencyCode, 
			EXCHANGE_RATE ExchangeRate,
			C.CurrencyDescription CurrencyDescription,
			K1CURRENCY_CODE ISOCode,
			FORMAT( K1PERIOD_OF_TIME, 'yyyy/MM', 'en-US' ) JoinMonth
	FROM	EDW_PREPROD.dbo.EDW_TIRS_ROE R
	JOIN	EDW_PREPROD.dbo.LOOKUP_MONTH_END mend ON FORMAT( DATEADD(MONTH,-1, K1PERIOD_OF_TIME) , 'yyyy/MM', 'en-US' ) = mend.ReportingMonth
	OUTER APPLY (SELECT TOP 1 CurrencyDescription FROM AW_SRC.static_data.LOOKUP_GENIUS_CURRENCYRATES C WHERE R.K1CURRENCY_CODE=C.ISOCode ORDER BY C.ExchangeRateDate DESC) C
	WHERE	TIRS_CURRENCY_CODE IN ('VEF','GTQ','DOP','IRR','GYD','CRC','ARS','PYG','VEB','CNV')
	AND		K1PERIOD_OF_TIME > '2015/10/01' 
	AND		@vdt_data_datetime > mend.CloseDate -- only add after month close (in case rates change)

	EXCEPT
	SELECT 	ExchangeRateDate,
			CurrencyCode,
			ExchangeRate,
			CurrencyDescription,
			ISOCode,
			JoinMonth
	FROM	EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
	WHERE	ISOCode IN ('VEF','GTQ','DOP','IRR','GYD','CRC','ARS','PYG','VEB','CNV')
	AND		CAST(JoinMonth+'/01' AS DATETIME) > '2015/10/01'
				

	 ---- TRACK DUE DATE CHANGES FOR ATB
	 

		       SELECT 
                    doc_key,doc_type_cd COLLATE Latin1_General_CI_AI doc_type_cd  ,acct_to_dt,due_dt, create_dt
				into	 #doc_key_hist
				 FROM    SRC_TIRS_DB.dbo.acct_doc
				 WHERE status_flg <> 't'
					 					 
		
					 
			CREATE TABLE #T4 (
				doc_key			INT NOT NULL,
				doc_type_cd		VARCHAR(3)	COLLATE Latin1_General_CI_AI NULL,
				due_dt			DATETIME NULL,
				acct_to_dt		DATETIME NULL,
				[RowIsCurrent]	char	(1)	COLLATE Latin1_General_CI_AI NULL,
				[START_DATE]	datetime	 NULL,
				[END_DATE]		datetime	 NULL
				);
				

					INSERT INTO #T4 (doc_key,doc_type_cd,due_dt,acct_to_dt,	[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE]					)
					 Select		     doc_key,doc_type_cd,due_dt,acct_to_dt,'Y' as RowIsCurrent  , [START_DATE] , '12/31/9999' as [END_DATE]  
			  From   (
					Merge  EDW_PREPROD.dbo.[TIRS_ACCTDOC_HISTORY] AS Target
					  USING  #doc_key_hist as Source
					  ON     Target.doc_key	= Source.doc_key
					 WHEN NOT MATCHED BY TARGET
					  THEN	
						INSERT (	   doc_key,	doc_type_cd		  ,	      due_dt,		 acct_to_dt		,[RowIsCurrent]		 ,[START_DATE]  ,[END_DATE]	  )
						Values (Source.doc_key,	Source.doc_type_cd,Source.due_dt, Source.acct_to_dt		,'Y'				 ,Source.create_dt		, '12/31/9999')
					WHEN MATCHED AND Target.RowIsCurrent = 'Y' 
					  and EXISTS
							 (SELECT Source.doc_key,Source.doc_type_cd,	Source.due_dt, Source.acct_to_dt
							  EXCEPT
							  SELECT Target.doc_key,Target.doc_type_cd, Target.due_dt, Target.acct_to_dt)
					  THEN 
						UPDATE SET RowIsCurrent = 'N', Target.end_date =  @vdt_data_datetime, Target.UpdateDatetime = GETDATE()
					   Output $ACTION ActionOut,Source.doc_key, Source.doc_type_cd, Source.due_dt, Source.acct_to_dt, @vdt_data_datetime as  start_date
		  
					   ) AS MergeOut
				  WHERE  MergeOut.ActionOut = 'UPDATE'
				  ;
  
			
				INSERT   EDW_PREPROD.dbo.[TIRS_ACCTDOC_HISTORY]
				(
				doc_key			,
				doc_type_cd		,
				due_dt			,
				acct_to_dt		,
				[RowIsCurrent]	,
				[START_DATE]	,
				[END_DATE]		,
				[InsertDatetime]
				)

				SELECT 	doc_key	,	doc_type_cd		,		due_dt			,		acct_to_dt		,	[RowIsCurrent]	,	[START_DATE]	,	[END_DATE], GETDATE()		 from #T4

				DROP TABLE #T4
				DROP TABLE #doc_key_hist



-- L10 update for EUC 
	UPDATE tcodes
            SET
                L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ'),
				UpdateDatetime = GETDATE()
            FROM
                EDW_PREPROD.dbo.T_Code_History tcodes
                LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup sol2Lookup
                    ON tcodes.solvency_II_regulatory_key=sol2Lookup.solvency_II_regulatory_key
                LEFT JOIN  MDS.mdm.Solvency_Class Sol2Map
                    ON sol2Lookup.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)]= CONVERT(VARCHAR(250), Sol2Map.[Eiopa Line of Business] COLLATE DATABASE_DEFAULT) AND Sol2Map.VersionFlag='Current'
            WHERE   tcodes.MBU='EUC'
			AND NOT	L10=ISNULL(NULLIF(CAST(Sol2Map.[EUC L10 Coding] AS VARCHAR(5)),''),'ZZZ')


        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
  

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id,
		   @pn_max_external_event_id  = @vn_max_event_id				
						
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

