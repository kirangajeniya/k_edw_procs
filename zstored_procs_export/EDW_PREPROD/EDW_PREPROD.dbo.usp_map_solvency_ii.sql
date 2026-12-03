-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_map_solvency_ii


-- EXEC EDW_PREPROD.[dbo].[usp_map_solvency_ii]

CREATE   PROCEDURE [dbo].[usp_map_solvency_ii]
	@replaceNullWith9999 BIT = 0
WITH RECOMPILE
AS 
/*****************************************************************************
            **   Name:		dbo.usp_map_solvency_ii
            **   Desc:		Post build fixes
            **   Tables:	Multiple
            **               
            **
            **    Date:		    Author:             Description:
            **    ----------    ------------        ----------------------------
            **    2013-04-11    Tom Pickrell		Initial version
            **    2013-05-10    Tom Pickrell		Add solvency II to rs_direct_account
            **    2013-11-05    Tom Pickrell		Add trans lob oid fix for aviation
            **    2013-12-02    Tom Pickrell		Remove transaction logic for build performance
            **    2015-05-20    Tom Pickrell		Change update statement for rs_direct_unerwriting to only update transactions that are coded in todays run, instead of all transactions
            **    2016-11-15    Tom Pickrell		Only update records in rs_direct_account where accounting_period_date >= partition date
            **    2017-02-02    Tom Pickrell		Update to use policy_source from MPD table
            **    2017-07-12    Tom Pickrell		Update rsdu update statement to account for nulls in the stats column
            **    2017-12-04    Tom Pickrell		Update mapping query to use table MAP_TRANSACTION_LOB_EDW
            **    2017-12-12    Tom Pickrell		Update actuariallob update for Websure
            **    2018-03-23    Robert Mc Gonigle	Ensure correct POLICY_SOURCE value in RSDA for Websure records with 'Unknown' policy numbers.
            **    2018-07-27    Tom Pickrell		Update rsdu code to utilize business type and actuariallob from rsdu
            **    2018-08-09    Tom Pickrell		Update to use MAP_TRANSACTION_INSURER_EDW table
            **    2021-04-08    Tom Pickrell		Update rsdc code to actuariallob from rsdc
            **    2021-06-10    Robert Mc Gonigle   ECU-24 TIRS related code moved to EDW_PREPROD.dbo.usp_map_solvency_ii_TIRS_ONLY
            **    2021-06-25    Tom Pickrell		Update rsdu code to not utilize the solvency_II_regulatory_rdu and solvency_II_regulatory_rdu_tocode tables, and update rsdu directly
            **    2024-01-09    Tom Pickrell		Update rsda code to set current partition solvency_II_regulatory_key = -9999 before running mapping logic
            **    2024-05-10    Ben Renshaw		    Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
            **    2024-09-30    Tom Pickrell		Update to use MAP_TRANSACTION_ASLOB_EDW table
			**    2024-10-15    Iryna Deina         Improving perfomance: UPD2, UPD7, UPD10, UPD12, UPD24
			**    2025-04-22	Vl.Savchuk			DENG-59 Updating of records created by current build only + notifications
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
    
	DECLARE 
		@nullCount					BIGINT = 0,
		@nullMsg					VARCHAR(MAX) = ''	

    DECLARE
		@vs_process_name			VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id			BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed			BIGINT ,
        @vdt_data_datetime			DATETIME ,
        @vs_user_message			VARCHAR(8000) ,
        @vn_error					INT ,
        @vn_error_severity			INT ,
        @vn_error_state				INT ,
        @vs_object_name				VARCHAR(50)

    SET @vn_error					= 0
    SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed			= 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name ) 
    BEGIN             
		SET @vs_user_message = 'Error: Initial logging failed ' + @vs_process_name + '.  Process was halted.'
						
		/*Log error in error_log table */
		EXEC etl.dbo.insert_error_log 
			@process_name	= @vs_process_name,
			@object_name	= @vs_object_name,
			@user_message	= @vs_user_message, 
			@status			= 0,
			@remedy			= 'Contact EDW team'

		/*Raise error to SQL Agent*/
		SET @vn_error_severity	= 1 ;
		SET @vn_error_state		= 10 ;
		RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
    END

    ELSE 
    BEGIN
		BEGIN TRY
            --BEGIN TRANSACTION 

			DECLARE @vdt_partition_date DATETIME

			SELECT  @vdt_partition_date = current_partition_date
			FROM    EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'

			DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
			DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

			---------------------------------------------------------
			-- UPD1 -- RS_DIRECT_UNDERWRITING
			---------------------------------------------------------
			UPDATE  EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING
			SET     TXN_PROD_DEPT_NM = pd.BE_NAME
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING	rs
			INNER JOIN EDW_PREPROD.cognos.att_prod_dept			pd	ON  rs.TXN_PROD_DEPT_CD = pd.prod_dept_cd COLLATE database_default 
																	AND pd.END_DATE = '12/31/9999'
			WHERE	rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND rs.DIRECT_MSTR_PLCY_OID LIKE 'L%'					

			---------------------------------------------------------
			-- UPD2 -- RS_DIRECT_UNDERWRITING
			---------------------------------------------------------
			UPDATE RSU
			SET ActuarialLOB = IIF(ISNULL(APE.AwwFlag,'N') <> 'Y', 
											alm.actuariallob + IIF(MTI.TRANSACTION_INSURER_CODE='DNA' AND mpd.RISK_LOC_CTRY_CD='CANAD','-CAN','')  COLLATE database_default,
											RSU.ActuarialLOB COLLATE database_default
									)
			FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING		RSU (NOLOCK) 
			/*LEFT JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW			MPE		ON RSU.PART_OID = MPE.BE_ID AND MPE.END_DATE = '12/31/9999'
			LEFT JOIN [MDS].[mdm].[Participant]						P		ON P.code = MPE.PART_CD COLLATE database_default
			LEFT JOIN [MDS].[mdm].Participant_Groups				PG		ON P.Participant Group_ID = PG.ID
			LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup	SOL		ON SOL.solvency_II_regulatory_key = RSU.solvency_II_regulatory_key
			LEFT JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY			ORGCUR	ON ORGCUR.BE_ID = RSU.ORIG_ORIG_CURR_OID*/
			LEFT JOIN [EDW_PREPROD].dbo.MAP_TRANSACTION_INSURER_EDW	MTI		ON RSU.TRANSACTION_INSURER_OID = MTI.BE_ID AND MTI.END_DATE = '9999-12-31'
			/*LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW	ASLOB	ON RSU.TRANSACTION_ASLOB_OID = ASLOB.BE_ID AND ASLOB.END_DATE='9999-12-31'
			LEFT JOIN DM_DataStandard.[SunGL].[ASLOBMap]			AM		ON AM.EdwASLOBCode = ASLOB.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT*/
			LEFT JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH					BR		ON RSU.TXN_BRCH_OID = br.BE_ID AND BR.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW		LOB		ON RSU.TRANSACTION_LOB_OID = LOB.BE_ID AND LOB.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW					CLM		ON RSU.CLM_SECT_OID = CLM.BE_ID --AND CLM.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT				MPD		ON MPD.BE_ID = RSU.DIRECT_MSTR_PLCY_OID --AND MPD.END_DATE='9999-12-31'
			/*LEFT JOIN EDW_PREPROD.cognos.att_brkr					ABE		on ABE.old_be_id = MPD.BRKR and ABE.end_date = '9999-12-31 00:00:00.000'
			LEFT JOIN EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE			MAB		on MAB.CompanyCode = ABE.BRKR_CD collate database_default
			LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping			DG8M	on MAB.BrokerTypeCode = DG8M.Broker_Type_Code 
																			and isnull(ABE.[role],'') = isnull(nullif(DG8M.PartyRole,''),isnull(abe.[role],'')) collate database_default
			--LEFT JOIN DM_DataStandard.[SunGL].[LegalEntityBranchMap] LEG ON LEG.LegalEntityCode = ISNULL(MTI.TRANSACTION_INSURER_CODE,'') COLLATE DATABASE_DEFAULT AND  LEG.BranchCode = BR.TXN_BRCH_CD COLLATE DATABASE_DEFAULT */
			LEFT  JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW		APAE	ON APAE.PLCY_NBR = MPD.PLCY_NBR
			OUTER APPLY ( SELECT TOP 1 * 
							FROM DM_DataStandard.dbo.DirectL1Mapping DL1M 
						   WHERE 1=1
							AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode  AS VARCHAR(100)),'%') ,ISNULL(MTI.TRANSACTION_INSURER_CODE,'')) = ISNULL(MTI.TRANSACTION_INSURER_CODE,'')  
							AND ISNULL(NULLIF(CAST(DL1M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ,'')) = ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, BR.TXN_BRCH_CD ) ,'')
							AND ISNULL(NULLIF(CAST(DL1M.RISK_LOC_CTRY_CD AS VARCHAR(100)),'%') ,ISNULL(mpd.RISK_LOC_CTRY_CD,'') )	     = ISNULL(mpd.RISK_LOC_CTRY_CD,'') 										
						   ORDER BY Priority_Key DESC
						) DL1M
			LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping			D6		ON BR.TXN_BRCH_CD = D6.branchcode
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW					APE		ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD AND APE.END_DATE='9999-12-31'
			/*OUTER APPLY ( SELECT TOP 1 * 
							FROM DM_DataStandard.dbo.DirectL2Mapping DL2M
						   WHERE 1=1
							AND ISNULL(NULLIF(CAST(DL2M.BranchCode	AS VARCHAR(100)),'%') ,ISNULL( BR.TXN_BRCH_CD ,''))	= ISNULL( BR.TXN_BRCH_CD ,'')
							AND ISNULL(NULLIF(CAST(DL2M.awwflag		AS VARCHAR(100)),'%') ,ISNULL(APE.AwwFlag,''))		= ISNULL(APE.AwwFlag,'')
							AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD	AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))	= ISNULL(MPD.ASSMD_DIRECT_CD,'')
							AND ISNULL(NULLIF(CAST(DL2M.prod_dept_cd	AS VARCHAR(100)),'%') ,ISNULL( RSU.TXN_PROD_DEPT_CD,''))= ISNULL( RSU.TXN_PROD_DEPT_CD ,'')
						  ORDER BY Priority_Key DESC
						) DL2M
			LEFT JOIN DM_DataStandard.dbo.STATECODE					SC		ON SC.State    =  MPD.ASSRD_ST */
			OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.DirectL3Mapping DL3M 
						  WHERE 1=1
							AND ISNULL(NULLIF(CAST(DL3M.prod_dept_cd	AS VARCHAR(100)),'%') ,COALESCE(  IIF(CLM.BE_ID IS NULL, RSU.TXN_PROD_DEPT_CD,mpd.PLCY_PROD_DEPT_CD ),mpd.PLCY_PROD_DEPT_CD,'')) = COALESCE(IIF(CLM.BE_ID IS NULL, RSU.TXN_PROD_DEPT_CD,mpd.PLCY_PROD_DEPT_CD ),mpd.PLCY_PROD_DEPT_CD,'')
							AND ISNULL(NULLIF(CAST(DL3M.lob_cd			AS VARCHAR(100)),'%') ,ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,''))	= ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,'') 
							AND ISNULL(NULLIF(CAST(DL3M.legalentitycode AS VARCHAR(100)),'%') ,COALESCE(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT, mpd.INSRD_CD,'')  )			 = COALESCE(MTI.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT, mpd.INSRD_CD,'') 
							AND ISNULL(NULLIF(CAST(DL3M.BranchCode		AS VARCHAR(100)),'%') ,ISNULL( BR.TXN_BRCH_CD ,''))				 	= ISNULL(BR.TXN_BRCH_CD,'')
							AND ISNULL(NULLIF(CAST(DL3M.BusinessType	AS VARCHAR(100)),'%') ,ISNULL(IIF( ape.POLICY_SOURCE='DRAGON', RSU.BUSINESSTYPECODE, APE.US_BUSINESS_TYPE_FLAG),'')) = ISNULL(IIF( ape.POLICY_SOURCE='DRAGON', RSU.BUSINESSTYPECODE, APE.US_BUSINESS_TYPE_FLAG),'')  
						  ORDER BY Priority_Key DESC  
						) DL3M
			/*OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.L4Mapping		DL4M
						  WHERE ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(DT_LOSS_FROM),'') ) = ISNULL(YEAR(DT_LOSS_FROM),'')
							AND ISNULL(NULLIF(CAST(DL4M.cat_key AS VARCHAR(100)),'%'),COALESCE(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'') ) = COALESCE(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'')
							AND ISNULL(NULLIF(CAST(DL4M.Source_System AS VARCHAR(100)),'%'),ISNULL(APE.POLICY_SOURCE,''))= ISNULL(APE.POLICY_SOURCE,'')																	
						  ORDER BY Priority_Key DESC
						) DL4M */
			OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.ActuarialLobMap ALM
						  WHERE ISNULL(NULLIF(alm.L01,'%'),ISNULL(DL1M.l1,'ZZZ' )) = ISNULL(DL1M.l1,'ZZZ' ) COLLATE database_default
							AND ISNULL(NULLIF(ALM.L03,'%'),ISNULL(DL3M.l3,'ZZZ'))  = ISNULL(DL3M.l3,'ZZZ') 	COLLATE database_default
							AND ISNULL(NULLIF(ALM.l06,'%'),ISNULL(D6.l6,'ZZZ'))    = ISNULL(D6.l6,'ZZZ') 	COLLATE database_default
							AND ISNULL(NULLIF(ALM.FINPRODGROUP,'%'),ISNULL(rsu.FINPRODGROUP,''))			= ISNULL(rsu.FINPRODGROUP,'')		COLLATE database_default
							AND ISNULL(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(br.TXN_BRCH_CD,''))		= ISNULL(br.TXN_BRCH_CD,'') 		COLLATE database_default
							AND ISNULL(NULLIF(ALM.lob_cd,'%'),ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,''))		= ISNULL(lob.TRANSACTION_LINE_OF_BUSIN,'')	COLLATE database_default
							AND ISNULL(NULLIF(ALM.PolicyCoverageType,'%'),ISNULL(mpd.PLCY_COV_TYPE_CD,''))	= ISNULL(mpd.PLCY_COV_TYPE_CD,'')			COLLATE database_default
							AND ISNULL(NULLIF(ALM.source_key,-1),ISNULL(rsu.source_key,0))    				= ISNULL(rsu.source_key,0)							
						  ORDER BY ALM.ActuarialLobMapId DESC 
						) ALM
			WHERE RSU.accounting_period_date = @vdt_partition_date
				AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
			
			---------------------------------------------------------
			-- UPD3 -- RS_DIRECT_UNDERWRITING
			---------------------------------------------------------
 			UPDATE RSU
               SET ActuarialLOB = ISNULL(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
			LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT			pol			ON pol.BE_ID = RSU.DIRECT_MSTR_PLCY_OID 
			LEFT JOIN edw_preprod.dbo.att_plcy_edw				att_plcy	ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW	Aff			ON att_plcy.PLCY_NBR = aff.plcy_nbr 
			LEFT JOIN (SELECT * 
						 FROM edw_staging.dbo.stg_cbe_policy_act_lob 
						WHERE ISNULL(MasterAffiliateFlag,'') IN ('M','A','S')
						) act_lob 
						   ON  pol.branch_cd = act_lob.BranchCode			COLLATE database_default
						   AND pol.insrd_cd  = act_lob.InsurerCode			COLLATE database_default 
						   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
						   AND POL.PLCY_PROD_DEPT_NAME = act_lob.PRODUCTDEPARTMENTNAME	COLLATE DATABASE_DEFAULT
						   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
						   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType		COLLATE database_default 
						   AND ISNULL(att_plcy.masteraffiliateflag,'-9999') = ISNULL(act_lob.MasterAffiliateFlag,'-9999')	COLLATE database_default
						   AND ISNULL(aff.affiliate_branch_cd,'Uncoded')    = ISNULL(act_lob.affiliate_branch_cd,'Uncoded')	COLLATE database_default
			WHERE RSU.accounting_period_date = @vdt_partition_date
			  AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
			  AND ISNULL(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' 
			  AND ISNULL(att_plcy.AwwFlag,'N') = 'Y'
			
			---------------------------------------------------------
			-- UPD4 -- RS_DIRECT_UNDERWRITING
			---------------------------------------------------------
 			UPDATE RSU
               SET ActuarialLOB = ISNULL(act_lob.actuarialLOB,'Uncoded')
            FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING	RSU (NOLOCK) 
			LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT		pol			ON pol.BE_ID=RSU.DIRECT_MSTR_PLCY_OID 
			LEFT JOIN EDW_PREPROD.dbo.att_plcy_edw			att_plcy	ON att_plcy.mstr_plcy_cd=pol.mstr_plcy_cd
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff		ON att_plcy.PLCY_NBR=aff.plcy_nbr 
			LEFT JOIN (SELECT * 
						 FROM edw_staging.dbo.stg_cbe_policy_act_lob 
						WHERE ISNULL(MasterAffiliateFlag,'') in ('M','A','S') 
						  AND ISNULL(CanadaFlag,'N')='Y'
						) act_lob 
						   ON  pol.branch_cd = act_lob.BranchCode	COLLATE database_default
						   AND pol.insrd_cd  = act_lob.InsurerCode	COLLATE database_default 
						   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
						   AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName	COLLATE database_default
						   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
						   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType 	COLLATE database_default 
						   AND ISNULL(att_plcy.masteraffiliateflag,'-9999') = ISNULL(act_lob.MasterAffiliateFlag,'-9999')	COLLATE database_default
						   AND ISNULL(aff.affiliate_branch_cd,'Uncoded')    = ISNULL(act_lob.affiliate_branch_cd,'Uncoded')	COLLATE database_default
						   ----
						   AND IIF(pol.RISK_LOC_CTRY_NAME='CANADA','Y','N') = IIF(act_lob.CanadaFlag='Y','Y','N')
            WHERE RSU.accounting_period_date = @vdt_partition_date
			  AND (RSU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSU.accounting_period_date, RSU.insert_datetime, @builds_count) = 1 )
			  AND ISNULL(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' 
			  AND ISNULL(att_plcy.AwwFlag,'N')='Y'
			  ----
              AND ISNULL(pol.RISK_LOC_CTRY_NAME,'') = 'CANADA' 
			  AND ISNULL(Pol.INSRD_CD,'') = 'DNA'  
			
			---------------------------------------------------------
			-- UPD5 -- ATT_PLCY_EDW
			---------------------------------------------------------
			UPDATE edw_preprod.dbo.att_plcy_edw
			   SET ACTUARIAL_LOB = ISNULL(actuarialLOB,'Uncoded')
			  FROM edw_preprod.dbo.att_plcy_edw					att_plcy 
			  INNER JOIN edw_preprod.dbo.map_policy_direct		pol		ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd 
			  LEFT  JOIN edw_staging.dbo.stg_cbe_policy_act_lob act_lob	ON pol.branch_cd = act_lob.BranchCode	COLLATE database_default
																	   AND pol.insrd_cd  = act_lob.InsurerCode	COLLATE database_default 
																	   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
																	   AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName	COLLATE database_default
																	   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
																	   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType		COLLATE database_default
			WHERE pol.POLICY_SOURCE <> 'DRAGON' 
			  AND pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level' 
			  AND ISNULL(att_plcy.AwwFlag,'N')='N'
			  AND ISNULL(act_lob.MasterAffiliateFlag,'') = '' 
			  AND ISNULL(att_plcy.ACTUARIAL_LOB,'Uncoded') = 'Uncoded'
			
			---------------------------------------------------------
			-- UPD6 -- ATT_PLCY_EDW
			---------------------------------------------------------
			UPDATE edw_preprod.dbo.att_plcy_edw
			   SET ACTUARIAL_LOB = ISNULL(actuarialLOB,'Uncoded')
			  FROM edw_preprod.dbo.att_plcy_edw					att_plcy 
			  INNER JOIN edw_preprod.dbo.map_policy_direct		pol		ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd 
			  LEFT  JOIN edw_staging.dbo.stg_cbe_policy_act_lob act_lob	ON pol.branch_cd = act_lob.BranchCode	COLLATE database_default
																	   AND pol.insrd_cd  = act_lob.InsurerCode	COLLATE database_default 
																	   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
																	   AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName	COLLATE database_default
																	   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
																	   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType 	COLLATE database_default
				WHERE pol.POLICY_SOURCE IN ('FIRSTGEN','WEBSURE') 
				  AND ISNULL(att_plcy.AwwFlag,'N') = 'N'
				  AND ISNULL(act_lob.MasterAffiliateFlag,'') = '' 
				  AND ISNULL(att_plcy.ACTUARIAL_LOB,'Uncoded') = 'Uncoded'
			
			---------------------------------------------------------
			-- UPD7 -- RS_DIRECT_CLAIM
			---------------------------------------------------------				
			/*DECLARE @REINSDESIGNATIONCODE1 varchar(10),
					@FFWWcode varchar(10)

			SET @REINSDESIGNATIONCODE1 = NULL  
			SET @FFWWcode = NULL */

			UPDATE RDC
			   SET ActuarialLOB = IIF(ISNULL(ape.AwwFlag,'N') <> 'Y'
									  ,alm.actuariallob+IIF(CASE WHEN mpd.POLICY_SOURCE <> 'DRAGON' THEN MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END='DNA' 
															AND mpd.RISK_LOC_CTRY_CD='CANAD'
															,'-CAN'
															,'' ) COLLATE database_default
									  ,RDC.ActuarialLOB COLLATE database_default)
			 FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM		RDC 
			 /*LEFT JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW	MPE	ON RDC.PART_OID = MPE.BE_ID AND MPE.END_DATE = '12/31/9999'
			 LEFT JOIN [MDS].[mdm].[Participant]			P	ON P.code=MPE.PART_CD COLLATE database_default
			 LEFT JOIN [MDS].[mdm].Participant_Groups		PG	ON P.[Participant Group_ID]=PG.ID
			 LEFT JOIN EDW_PREPROD.dbo.solvency_II_regulatory_lookup	SOL		ON SOL.solvency_II_regulatory_key=RDC.solvency_II_regulatory_key
			 LEFT JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY		ORGCUR	ON ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID */
			 LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT			MPD		ON MPD.BE_ID=RDC.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31'
			 /*LEFT JOIN EDW_PREPROD.cognos.att_brkr				ABE		ON ABE.old_be_id=MPD.BRKR AND ABE.end_date = '9999-12-31 00:00:00.000'
			 LEFT JOIN EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE			MAB		ON MAB.CompanyCode = ABE.BRKR_CD collate database_default
			 LEFT JOIN DM_DataStandard.dbo.DirectGD8Mapping			DG8M	ON MAB.BrokerTypeCode = DG8M.Broker_Type_Code and isnull(ABE.[role],'')=isnull(nullif(DG8M.PartyRole,''),isnull(abe.[role],'')) collate database_default
			 LEFT JOIN DM_DataStandard.dbo.DirectL5ClaimMapping 	D5		ON D5.ProductDepartmentCode= MPD.PLCY_PROD_DEPT_CD and d5.LOBCode=mpd.LOB_CD
			--LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_ASLOB_EDW		ASLOB	ON RSU.TRANSACTION_ASLOB_OID=ASLOB.BE_ID AND ASLOB.END_DATE='9999-12-31'
			LEFT OUTER JOIN DM_DataStandard.[SunGL].[ASLOBMap]		AM		ON AM.EdwASLOBCode=rdc.CLM_TXN_ASLOB COLLATE DATABASE_DEFAULT
			--LEFT JOIN EDW_PREPROD..MAP_TRANSACTION_LOB			LOB		ON RSU.TRANSACTION_LOB_OID = LOB.BE_ID AND LOB.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW					CLM		ON RDC.CLM_SECT_OID=CLM.BE_ID --AND CLM.END_DATE='9999-12-31' */
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW					APE		ON APE.MSTR_PLCY_CD=MPD.MSTR_PLCY_CD AND APE.END_DATE='9999-12-31'
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW		APAE	ON APAE.PLCY_NBR= MPD.PLCY_NBR
			--LEFT JOIN  DM_DataStandard.[SunGL].[LegalEntityBranchMap] LEG ON LEG.LegalEntityCode = CASE WHEN APE.POLICY_SOURCE='GENIUS' THEN  MPD.INSRD_CD ELSE RDC.TRANSACTION_INS_CD END  COLLATE DATABASE_DEFAULT AND  LEG.BranchCode = mpd.BRANCH_CD COLLATE DATABASE_DEFAULT 
			OUTER APPLY (SELECT TOP 1 * 
						   FROM  DM_DataStandard.dbo.DirectL1Mapping DL1M 
						  WHERE 1=1
							AND ISNULL(NULLIF(CAST(DL1M.LegalEntityCode  AS VARCHAR(100)),'%') ,IIF(mpd.POLICY_SOURCE='Dragon',RDC.TRANSACTION_INS_CD,MPD.INSRD_CD) COLLATE DATABASE_DEFAULT )	= IIF(mpd.POLICY_SOURCE='Dragon',RDC.TRANSACTION_INS_CD,MPD.INSRD_CD) COLLATE DATABASE_DEFAULT 
							AND ISNULL(NULLIF(CAST(DL1M.BranchCode       AS VARCHAR(100)),'%') ,ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD COLLATE DATABASE_DEFAULT ),''))		 	= ISNULL(COALESCE(apae.AFFILIATE_BRANCH_CD, mpd.BRANCH_CD COLLATE DATABASE_DEFAULT )     ,'')	
							AND ISNULL(NULLIF(CAST(DL1M.RISK_LOC_CTRY_CD AS VARCHAR(100)),'%') ,ISNULL(mpd.RISK_LOC_CTRY_CD,'') ) = ISNULL(mpd.RISK_LOC_CTRY_CD,'') 										
						   ORDER BY Priority_Key DESC
						) DL1M
			--LEFT JOIN DM_DataStandard.dbo.DirectL2Mapping DLM ON DLM.USBusinessflag=  ape.US_BUSINESS_TYPE_FLAG               AND DLM.ASSMD_DIRECT_CD = MPD.ASSMD_DIRECT_CD
			/*OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.DirectL2Mapping DL2M 
						  WHERE 1=1
							AND ISNULL(NULLIF(CAST(DL2M.BranchCode AS VARCHAR(100)),'%') ,ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,'')) = ISNULL(mpd.BRANCH_CD COLLATE DATABASE_DEFAULT,'')
							AND ISNULL(NULLIF(CAST(DL2M.awwflag AS VARCHAR(100)),'%') ,ISNULL(APE.AwwFlag,'')) = ISNULL(APE.AwwFlag,'')
							AND ISNULL(NULLIF(CAST(DL2M.ASSMD_DIRECT_CD	AS VARCHAR(100)),'%') ,ISNULL(MPD.ASSMD_DIRECT_CD,''))	= ISNULL(MPD.ASSMD_DIRECT_CD,'')
							AND ISNULL(NULLIF(CAST( DL2M.prod_dept_cd AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,''))= ISNULL(MPD.PLCY_PROD_DEPT_CD ,'')
							AND ISNULL(NULLIF(CAST(DL2M.fwwflag AS VARCHAR(100)),'%') ,ISNULL( LEFT(@FFWWcode,1),''))			= ISNULL( IIF(LEFT(@FFWWcode,1) ='S' AND @REINSDESIGNATIONCODE1 <>'RD104','S',IIF(LEFT(@FFWWcode,1) IN ('S','P'),'P','')),'') 
							AND ISNULL(NULLIF(CAST(DL2M.RD1 AS VARCHAR(100)),'%') ,ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),'')) =  ISNULL(IIF((@REINSDESIGNATIONCODE1 ='RD104' AND @FFWWcode IS Not NULL ),'','Y'),'') COLLATE DATABASE_DEFAULT
						  ORDER BY Priority_Key DESC  
						) DL2M*/
			LEFT JOIN DM_DataStandard.dbo.DirectL6Mapping			D6		ON mpd.BRANCH_CD= D6.branchcode
			--LEFT JOIN EDW_PREPROD.dbo.MAP_TIME					MT		ON MT.BE_ID = RDC.REPORTING_DAY__OID
			/*LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=ORGCUR.ORIG_CURR_CD  AND RTOCUSD.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	RT1		ON RT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1  AND RT1.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	RT2		ON RT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2  AND RT2.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )   
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	SRTOCUSD ON SRTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=RDC.SettCurrCode  AND SRTOCUSD.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	SRT1	ON SRT1.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_1  AND SRT1.JoinMonth=FORMAT(RDC.accounting_period_date, 'yyyy/MM', 'en-US' )
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	SRT2	ON SRT2.ISOCode COLLATE DATABASE_DEFAULT=DL1M.RPT_CURR_CODE_2  AND SRT2.JoinMonth=FORMAT( RDC.accounting_period_date, 'yyyy/MM', 'en-US' ) */  
			--LEFT JOIN DM_DataStandard.dbo.STATECODE				SC		ON SC.State =  MPD.ASSRD_ST 
			OUTER APPLY (SELECT TOP 1 *
						   FROM DM_DataStandard.dbo.DirectL3Mapping DL3M 
						  WHERE 1=1
							AND ISNULL(NULLIF(CAST( DL3M.prod_dept_cd AS VARCHAR(100)),'%') ,ISNULL( MPD.PLCY_PROD_DEPT_CD ,'')) = ISNULL(MPD.PLCY_PROD_DEPT_CD ,'')
							--AND ISNULL(NULLIF(CAST(DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(mpd.LOB_CD,''))= ISNULL(mpd.LOB_CD,'') 
							AND ISNULL(NULLIF(CAST(DL3M.lob_cd AS VARCHAR(100)),'%'),ISNULL(MPD.PLCY_LOB_CD,''))	= ISNULL(MPD.PLCY_LOB_CD,'') 
							AND ISNULL(NULLIF(CAST(DL3M.legalentitycode AS VARCHAR(100)),'%'),ISNULL( IIF(mpd.POLICY_SOURCE<>'Dragon',MPD.INSRD_CD,RDC.TRANSACTION_INS_CD) COLLATE DATABASE_DEFAULT,''))= ISNULL( IIF(mpd.POLICY_SOURCE<>'Dragon',MPD.INSRD_CD,RDC.TRANSACTION_INS_CD) COLLATE DATABASE_DEFAULT,'') 
							AND ISNULL(NULLIF(CAST(DL3M.BranchCode AS VARCHAR(100)),'%') ,ISNULL(mpd.BRANCH_CD,''))	= ISNULL(mpd.BRANCH_CD,'')
							AND ISNULL(NULLIF(CAST(DL3M.BusinessType AS VARCHAR(100)),'%') ,ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')) = ISNULL(APE.US_BUSINESS_TYPE_FLAG,'')  
						  ORDER BY Priority_Key DESC  
						) DL3M
			/*OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.L4Mapping DL4M 
						  WHERE ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(DT_LOSS_FROM),'') ) = ISNULL(YEAR(DT_LOSS_FROM),'')
							AND ISNULL(NULLIF(CAST(DL4M.cat_key AS VARCHAR(100)),'%'),coalesce(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'') ) = COALESCE(NULLIF(LVL1_CAT_CD,'-9999'), NULLIF(LVL2_CAT_CD,'-9999'),'')
							AND ISNULL(NULLIF(CAST(DL4M.Source_System AS VARCHAR(100)),'%'),ISNULL(mpd.POLICY_SOURCE,''))= ISNULL(mpd.POLICY_SOURCE,'')																	
						  ORDER BY Priority_Key DESC
						) DL4M */
			OUTER APPLY (SELECT TOP 1 * 
						   FROM DM_DataStandard.dbo.ActuarialLobMap ALM 
						  WHERE ISNULL(NULLIF(alm.L01,'%'),ISNULL(DL1M.l1,'ZZZ' )) = ISNULL(DL1M.l1,'ZZZ' )	COLLATE database_default
							AND ISNULL(NULLIF(ALM.L03,'%'),ISNULL(DL3M.l3,'ZZZ'))  = ISNULL(DL3M.l3,'ZZZ')	COLLATE database_default
							AND ISNULL(NULLIF(ALM.l06,'%'),ISNULL(D6.l6,'ZZZ'))    = ISNULL(D6.l6,'ZZZ')	COLLATE database_default
							AND ISNULL(NULLIF(ALM.FINPRODGROUP,'%'),ISNULL(rdc.FINPRODGROUP,''))		= ISNULL(rdc.FINPRODGROUP,'')	COLLATE database_default
							AND ISNULL(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(mpd.BRANCH_CD,''))	= ISNULL(mpd.BRANCH_CD,'')		COLLATE database_default
							AND ISNULL(NULLIF(ALM.lob_cd,'%'),ISNULL(mpd.LOB_CD,''))    				= ISNULL(mpd.LOB_CD,'')			COLLATE database_default
							AND ISNULL(NULLIF(ALM.PolicyCoverageType,'%'),ISNULL(mpd.PLCY_COV_TYPE_CD,'')) = ISNULL(mpd.PLCY_COV_TYPE_CD,'') COLLATE database_default
							AND ISNULL(NULLIF(ALM.source_key,-1),ISNULL(RDC.source_key,0)) = ISNULL(RDC.source_key,0)
						ORDER BY ALM.ActuarialLobMapId DESC  
						) ALM
			WHERE RDC.accounting_period_date = @vdt_partition_date
				AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
			
			---------------------------------------------------------
			-- UPD8 -- RS_DIRECT_CLAIM
			---------------------------------------------------------	
 			UPDATE RDC
               SET ActuarialLOB = ISNULL(act_lob.actuarialLOB,'Uncoded')
              FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RDC (NOLOCK) 
			  LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	pol			ON pol.BE_ID = RDC.DIRECT_MSTR_PLCY_OID 
			  LEFT JOIN EDW_PREPROD.dbo.att_plcy_edw		att_plcy	ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
			  LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW	aff		ON att_plcy.PLCY_NBR = aff.plcy_nbr 
			  LEFT JOIN (SELECT * 
						   FROM edw_staging.dbo.stg_cbe_policy_act_lob 
						  WHERE ISNULL(MasterAffiliateFlag,'') IN ('M','A','S')
						) act_lob 
						   ON  pol.branch_cd = act_lob.BranchCode	COLLATE database_default
						   AND pol.insrd_cd  = act_lob.InsurerCode	COLLATE database_default 
						   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
						   AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName	COLLATE database_default
						   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
						   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType		COLLATE database_default 
						   AND ISNULL(att_plcy.masteraffiliateflag,'-9999') = ISNULL(act_lob.MasterAffiliateFlag,'-9999')	COLLATE database_default
						   AND ISNULL(aff.affiliate_branch_cd,'Uncoded')    = ISNULL(act_lob.affiliate_branch_cd,'Uncoded') COLLATE database_default
            WHERE RDC.accounting_period_date = @vdt_partition_date
			AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
			AND ISNULL(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' 
			AND ISNULL(att_plcy.AwwFlag,'N')='Y'
			
			---------------------------------------------------------
			-- UPD9 -- RS_DIRECT_CLAIM
			---------------------------------------------------------  
 			UPDATE RDC
               SET ActuarialLOB = ISNULL(act_lob.actuarialLOB,'Uncoded')
              FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RDC (NOLOCK) 
			LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT	pol		 ON pol.BE_ID=RDC.DIRECT_MSTR_PLCY_OID 
			LEFT JOIN EDW_PREPROD.dbo.att_plcy_edw		att_plcy ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
			LEFT JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON att_plcy.PLCY_NBR = aff.plcy_nbr 
			LEFT JOIN (SELECT * 
						 FROM edw_staging.dbo.stg_cbe_policy_act_lob
						WHERE ISNULL(MasterAffiliateFlag,'') IN ('M','A','S')
						  AND ISNULL(CanadaFlag,'N')='Y'
						) act_lob 
						   ON  pol.branch_cd = act_lob.BranchCode	COLLATE database_default
						   AND pol.insrd_cd  = act_lob.InsurerCode	COLLATE database_default 
						   AND pol.PLCY_PROD_GRP_NAME  = act_lob.ProductGroupName		COLLATE database_default
						   AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName	COLLATE database_default
						   AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName			COLLATE database_default
						   AND pol.PLCY_COV_TYPE_NAME  = act_lob.PolicyCoverageType		COLLATE database_default 
						   AND ISNULL(att_plcy.masteraffiliateflag,'-9999') = ISNULL(act_lob.MasterAffiliateFlag,'-9999')	COLLATE database_default
						   AND ISNULL(aff.affiliate_branch_cd,'Uncoded')    = ISNULL(act_lob.affiliate_branch_cd,'Uncoded')	COLLATE database_default
						   ----
						   AND IIF(pol.RISK_LOC_CTRY_NAME='CANADA','Y','N') = IIF(act_lob.CanadaFlag='Y','Y','N')
            WHERE RDC.accounting_period_date = @vdt_partition_date
			  AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
			  AND ISNULL(pol.PLCY_PROD_SECT_NAME,'') <> 'Not classified at this level' 
			  AND ISNULL(att_plcy.AwwFlag,'N')='Y'
			  ----
              AND ISNULL(Pol.RISK_LOC_CTRY_NAME,'') = 'CANADA' AND ISNULL(Pol.INSRD_CD,'')='DNA'                    
			
			---------------------------------------------------------
			-- UPD10 -- RS_DIRECT_CLAIM
			--------------------------------------------------------- 
			UPDATE x
			   SET solvency_II_regulatory_key = x.ShouldBe_solvency_II_regulatory_key
			  FROM (
					SELECT
						 rdc.solvency_II_regulatory_key
						,ShouldBe_solvency_II_regulatory_key = solII.solvency_II_regulatory_key
					 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	pol			ON RDC.DIRECT_MSTR_PLCY_OID = pol.BE_ID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW			ATT_PLCY	ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
					INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII ON solII.source = pol.POLICY_SOURCE 
																				AND ISNULL(solII.insurer_name,'Uncoded') = ISNULL(pol.INSRD_NAME,'Uncoded') 
																				AND ISNULL(solII.branch_name,'Uncoded')  = ISNULL(pol.BRANCH_NAME,'Uncoded') 
																				AND ISNULL(solII.product_group_name,'Uncoded') = ISNULL(pol.PLCY_PROD_GRP_NAME,'Uncoded') 
																				AND solII.product_department_code = pol.PLCY_PROD_DEPT_CD 
																				AND ISNULL(solII.sub_product,'Uncoded')	 = ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,'Uncoded') 
																				AND ISNULL(solII.lob_code,'Uncoded')     = ISNULL(pol.PLCY_LOB_CD,'Uncoded') 
																				AND ISNULL(solII.actuarial_lob,'Uncoded')= ISNULL(CASE  WHEN ATT_PLCY.POLICY_SOURCE = 'DRAGON' 
																																		THEN ISNULl(RDC.FINPRODGROUP,'Uncoded') 
																																		ELSE CASE WHEN ISNULL(RDC.ActuarialLOB,'Uncoded') = 'Uncoded' 
																																				  THEN ISNULL(ATT_PLCY.ACTUARIAL_LOB,'Uncoded') 
																																				  ELSE RDC.ActuarialLOB END 
																																		END,'Uncoded') 
																				AND ISNULL(solII.US_business_type,'Uncoded')       = ISNULL(ATT_PLCY.US_BUSINESS_TYPE,'Uncoded') 
																				AND ISNULL(solII.transaction_ASLOB_code,'Uncoded') = ISNULL(RDC.CLM_TXN_ASLOB,'Uncoded') 
																				AND ISNULL(solII.assumed_or_direct,'Uncoded')      = ISNULL(pol.ASSMD_DIRECT_NAME,'Uncoded')
																				/*AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
																				AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900')*/
																				AND COALESCE(pol.INCEPT__1, '1900-01-01') 
																					BETWEEN COALESCE(solII.InceptionFrom, '1900-01-01') AND COALESCE(solII.InceptionTo, '9999-12-31') 
					WHERE RDC.accounting_period_date = @vdt_partition_date
						AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
					) x
				WHERE x.ShouldBe_solvency_II_regulatory_key != COALESCE(x.solvency_II_regulatory_key, -1)
				
			---------------------------------------------------------
			-- UPD11 -- RS_DIRECT_CLAIM
			--------------------------------------------------------- 

			SELECT @nullCount = COUNT(*) FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND solvency_II_regulatory_key IS NULL
			
			-- Check If everything is processed
			IF @nullCount > 0
			BEGIN
				IF LEN(@nullMsg) > 0 SET @nullMsg = CONCAT(@nullMsg, CHAR(13), CHAR(10))
				SET @nullMsg = @nullMsg + 'RS_DIRECT_CLAIM - ' + CONVERT(VARCHAR, @nullCount) + ' record(s) in today data with NULL in solvency_II_regulatory_key field.';

				IF @replaceNullWith9999 = 1
				BEGIN
					UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
					   SET solvency_II_regulatory_key = -9999
					 WHERE accounting_period_date = @vdt_partition_date 
						AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
					   AND solvency_II_regulatory_key IS NULL
				END
			END

			
			---------------------------------------------------------
			-- UPD12 -- RS_DIRECT_UNDERWRITING
			--------------------------------------------------------- 				 
			--Code solvency_II_regulatory_key transactions in rs_direct_underwriting

			UPDATE x
				SET solvency_II_regulatory_key = x.ShouldBe_solvency_II_regulatory_key
			   FROM (
					SELECT rs.solvency_II_regulatory_key
						,ShouldBe_solvency_II_regulatory_key = solII.solvency_II_regulatory_key
					  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING		rs
					 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT			pol			ON rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
					 INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW				ATT_PLCY	ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
					 LEFT  JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW	TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
					 LEFT  JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH				MAP_TRX_BRCH	ON RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
					 LEFT  JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW		MAP_TRANS_LOB	ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
					 LEFT  JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW	MP_TASLOB		ON RS.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID AND MP_TASLOB.END_DATE = '12/31/9999'
					 INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl	solII			ON solII.source = pol.POLICY_SOURCE 
																						   AND ISNULL(solII.insurer_name,'Uncoded') = ISNULL(TRX_INSURER.TRANSACTION_INSURER_NAME,'Uncoded') 
																						   AND ISNULL(solII.branch_name,'Uncoded')  = ISNULL(MAP_TRX_BRCH.TXN_BRCH_NAME,'Uncoded') 
																						   AND ISNULL(solII.product_group_name,'Uncoded') = ISNULL(pol.PLCY_PROD_GRP_NAME,'Uncoded') 
																						   AND solII.product_department_code		= RS.TXN_PROD_DEPT_CD 
																						   AND ISNULL(solII.sub_product,'Uncoded')	= ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,'Uncoded') 
																						   AND ISNULL(solII.lob_code,'Uncoded')		= ISNULL(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN,'Uncoded') 
																						   AND ISNULL(solII.actuarial_lob,'Uncoded')= ISNULL(case when ATT_PLCY.POLICY_SOURCE = 'DRAGON' then RS.FINPRODGROUP else case when isnull(rs.ActuarialLOB,'Uncoded') = 'Uncoded' then ATT_PLCY.ACTUARIAL_LOB else rs.ActuarialLOB end end,'Uncoded') 
																						   AND ISNULL(solII.US_business_type,'Uncoded') = ISNULL(case 
																																					when rs.BUSINESSTYPECODE = 'B'	then 'Brokerage'
																																					when rs.BUSINESSTYPECODE = 'S'	then 'Specialty'
																																					when rs.BUSINESSTYPECODE = 'I'	then 'International'
																																					when rs.BUSINESSTYPECODE = 'X'	then 'Runoff'
																																					when rs.BUSINESSTYPECODE = '-9999' then 'Uncoded'
																																					else ATT_PLCY.US_BUSINESS_TYPE end
																																				,'Uncoded') 
																						   AND ISNULL(solII.transaction_ASLOB_code,'Uncoded') = ISNULL(MP_TASLOB.TRANSACTION_ASLOB_NAME,'Uncoded') 
																						   AND ISNULL(solII.assumed_or_direct,'Uncoded')      = ISNULL(pol.ASSMD_DIRECT_NAME,'Uncoded')
																						   /*AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
																						   AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900') */
																						   AND (COALESCE(pol.INCEPT__1, '1900-01-01') 
																								BETWEEN COALESCE(solII.InceptionFrom, '1900-01-01') AND COALESCE(solII.InceptionTo, '9999-12-31') )
					WHERE rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
					  AND rs.TXN_PROD_DEPT_CD IS NOT NULL
					) x
				WHERE x.ShouldBe_solvency_II_regulatory_key != COALESCE(x.solvency_II_regulatory_key, -1)
				
			---------------------------------------------------------
			-- UPD13 -- RS_DIRECT_UNDERWRITING
			--------------------------------------------------------- 	
			SELECT @nullCount = COUNT(*) FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND solvency_II_regulatory_key IS NULL
			
			-- Check If everything is processed
			IF @nullCount > 0
			BEGIN
				IF LEN(@nullMsg) > 0 SET @nullMsg = CONCAT(@nullMsg, CHAR(13), CHAR(10))
				SET @nullMsg = @nullMsg + 'RS_DIRECT_UNDERWRITING - ' + CONVERT(VARCHAR, @nullCount) + ' record(s) in today data with NULL in solvency_II_regulatory_key field.';

				IF @replaceNullWith9999 = 1
				BEGIN
					UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
					   SET solvency_II_regulatory_key = -9999
					 WHERE accounting_period_date = @vdt_partition_date 
						AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
					   AND solvency_II_regulatory_key IS NULL
				END
			END

			---------------------------------------------------------
			-- INSERT1 -- LOOKUP_ACCTS_TXN_INFO
			--------------------------------------------------------- 					                                                                                                
			--Code solvency_II_regulatory_key in rs_direct_account
				
			DELETE 
			  FROM EDW_PREPROD.dbo.LOOKUP_ACCTS_TXN_INFO
			 WHERE accounting_period_date >= @vdt_partition_date

			INSERT INTO EDW_PREPROD.dbo.LOOKUP_ACCTS_TXN_INFO
					(AUDIT_NBR
					,TRANSACTIONICPFLAG
					,TRANSACTIONICP
					,POLICY_SOURCE
					,DIRECT_MSTR_PLCY_OID
					,TRANSACTION_ASLOB_OID
					,solvency_II_regulatory_key
					,accounting_period_date)
			SELECT DISTINCT
					 rsu.AUDIT_NBR
					,rsu.TRANSACTIONICPFLAG
					,rsu.TRANSACTIONICP
					,mpd.POLICY_SOURCE
					,rsu.DIRECT_MSTR_PLCY_OID
					,rsu.TRANSACTION_ASLOB_OID
					,rsu.solvency_II_regulatory_key
					,rsu.accounting_period_date
			 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING	rsu
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	mpd		ON mpd.BE_ID = rsu.DIRECT_MSTR_PLCY_OID
			WHERE rsu.accounting_period_date >= @vdt_partition_date
						
			---------------------------------------------------------
			-- UPD14 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 	
			SELECT @nullCount = COUNT(*) FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND solvency_II_regulatory_key IS NULL
			
			-- Check If everything is processed
			IF @nullCount > 0
			BEGIN
				IF LEN(@nullMsg) > 0 SET @nullMsg = CONCAT(@nullMsg, CHAR(13), CHAR(10))
				SET @nullMsg = @nullMsg + 'RS_DIRECT_ACCOUNT - ' + CONVERT(VARCHAR, @nullCount) + ' record(s) in today data with NULL in solvency_II_regulatory_key field. ';

				IF @replaceNullWith9999 = 1
				BEGIN
					UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
					   SET solvency_II_regulatory_key = -9999
					 WHERE accounting_period_date = @vdt_partition_date 
						AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
					   AND solvency_II_regulatory_key IS NULL
				END
			END

			---------------------------------------------------------
			-- UPD15 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 					                                                                                                
			UPDATE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = rsu.POLICY_SOURCE
				  ,TRANSACTIONICP = rsu.TRANSACTIONICP
				  ,TRANSACTIONICPFLAG = rsu.TRANSACTIONICPFLAG
				  ,solvency_II_regulatory_key = rsu.solvency_II_regulatory_key
			  FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT			rsa
			 INNER JOIN EDW_PREPROD.dbo.LOOKUP_ACCTS_TXN_INFO	rsu ON  rsa.AuditNumber = rsu.AUDIT_NBR 
																	AND rsa.accounting_period_date = rsu.accounting_period_date 
																	AND rsa.DIRECT_MSTR_PLCY_OID = rsu.DIRECT_MSTR_PLCY_OID 
																	AND rsa.TRANSACTION_ASLOB_OID = rsu.TRANSACTION_ASLOB_OID
			 WHERE rsa.accounting_period_date = @vdt_partition_date
				AND (rsa.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsa.accounting_period_date, rsa.insert_datetime, @builds_count) = 1 )
			
			---------------------------------------------------------
			-- UPD16 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 					
			UPDATE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = rsu.POLICY_SOURCE
				  ,TRANSACTIONICP = rsu.TRANSACTIONICP
				  ,TRANSACTIONICPFLAG = rsu.TRANSACTIONICPFLAG
				  ,solvency_II_regulatory_key = rsu.solvency_II_regulatory_key
			FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT			rsa
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_ACCTS_TXN_INFO	rsu ON  rsa.AuditNumber = rsu.AUDIT_NBR 
																	AND rsa.accounting_period_date = rsu.accounting_period_date 
																	AND rsa.DIRECT_MSTR_PLCY_OID = rsu.DIRECT_MSTR_PLCY_OID
			WHERE rsa.accounting_period_date = @vdt_partition_date 
				AND (rsa.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsa.accounting_period_date, rsa.insert_datetime, @builds_count) = 1 )
				AND rsa.solvency_II_regulatory_key = -9999
			
			---------------------------------------------------------
			-- UPD17 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 									
			UPDATE EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = rsu.POLICY_SOURCE
				  ,TRANSACTIONICP = rsu.TRANSACTIONICP
				  ,TRANSACTIONICPFLAG = rsu.TRANSACTIONICPFLAG
				  ,solvency_II_regulatory_key = rsu.solvency_II_regulatory_key
			  FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT			rsa
			 INNER JOIN EDW_PREPROD.dbo.LOOKUP_ACCTS_TXN_INFO	rsu ON  rsa.AuditNumber = rsu.AUDIT_NBR 
																	AND rsa.accounting_period_date = rsu.accounting_period_date
			 WHERE rsa.accounting_period_date = @vdt_partition_date 
   				AND (rsa.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsa.accounting_period_date, rsa.insert_datetime, @builds_count) = 1 )
				AND rsa.solvency_II_regulatory_key = -9999
			
			---------------------------------------------------------
			-- UPD18 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = 'DRAGON'
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND POLICY_SOURCE IS NULL 
			   AND LEFT(DIRECT_MSTR_PLCY_OID , 1) = 'D'
			
			---------------------------------------------------------
			-- UPD19 -- RS_DIRECT_ACCOUNT
			--------------------------------------------------------- 
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = 'OPENBOX'
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND POLICY_SOURCE IS NULL 
			   AND LEFT(DIRECT_MSTR_PLCY_OID , 1) = 'L'
			
			---------------------------------------------------------
			-- UPD20 -- RS_DIRECT_ACCOUNT
			---------------------------------------------------------
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = 'PREMIUM'
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND POLICY_SOURCE IS NULL 
			   AND LEFT(DIRECT_MSTR_PLCY_OID , 1) = 'P'
			
			---------------------------------------------------------
			-- UPD21 -- RS_DIRECT_ACCOUNT
			---------------------------------------------------------
			--For Websure records where no policy number could be obtained, the default 'Unknown'
			--record has a POLICY_SOURCE of 'Genius', we want to update this to 'Websure'.
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = 'WEBSURE'
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND NULLIF(POLICY_SOURCE, 'GENIUS') IS NULL
			   AND source_key = 11
			
			---------------------------------------------------------
			-- UPD22 -- RS_DIRECT_ACCOUNT
			---------------------------------------------------------
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET POLICY_SOURCE = 'GENIUS'
			 WHERE accounting_period_date = @vdt_partition_date 
				AND (insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(accounting_period_date, insert_datetime, @builds_count) = 1 )
			   AND POLICY_SOURCE IS NULL 
			   AND LEFT(DIRECT_MSTR_PLCY_OID , 1) NOT IN ( 'D' , 'L' ,'P')
			
			---------------------------------------------------------
			-- UPD23 -- RS_DIRECT_ACCOUNT
			---------------------------------------------------------			
			-- Tom Pickrell 11-5-2013 Fix Aviation 
			UPDATE rs
			   SET TRANSACTION_LOB_OID = CASE
											WHEN TRANSACTION_LOB_OID = '184241346' THEN '183103538' -- HULL
											WHEN TRANSACTION_LOB_OID = '184241350' THEN '183103547' -- Liability
											ELSE TRANSACTION_LOB_OID 
										 END
			 FROM edw_preprod.dbo.map_policy_direct				mpd
			INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT		rs		ON rs.direct_mstr_plcy_oid = mpd.be_id
			INNER JOIN EDW_PREPROD.cognos.ATT_TRANSACTION_LOB	tlob	ON tlob.old_be_id = rs.TRANSACTION_LOB_OID			COLLATE database_default AND tlob.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.cognos.ATT_TRANSACTION_LOB	tl2		ON tl2.TRANSACTION_LINE_OF_BUSIN  = mpd.PLCY_LOB_CD COLLATE database_default AND tl2.END_DATE = '12/31/9999'
			WHERE rs.accounting_period_date = @vdt_partition_date 
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			  AND PLCY_PROD_DEPT_CD in ('avas','avga','aval','a1')
			
			---------------------------------------------------------
			-- UPD24 -- RS_DIRECT_ACCOUNT
			---------------------------------------------------------	
			UPDATE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
			   SET solvency_II_regulatory_key = solII.solvency_II_regulatory_key
			  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT	rs
			 INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT			pol				ON  rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
			 INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW				ATT_PLCY		ON  POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
			  LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER		ON  RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
			  LEFT JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH				MAP_TRX_BRCH	ON  RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
			  LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW		MAP_TRANS_LOB	ON  RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
			  LEFT JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW	MP_TASLOB		ON  RS.TRANSACTION_ASLOB_OID = MP_TASLOB.BE_ID AND MP_TASLOB.END_DATE = '12/31/9999'
			 INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl	solII			ON  solII.source = pol.POLICY_SOURCE 
																					AND ISNULL(solII.insurer_name,'Uncoded')  = ISNULL(TRX_INSURER.TRANSACTION_INSURER_NAME,'Uncoded') 
																					AND ISNULL(solII.branch_name,'Uncoded')   = ISNULL(MAP_TRX_BRCH.TXN_BRCH_NAME,'Uncoded') 
																					AND ISNULL(solII.product_group_name,'Uncoded')     = ISNULL(pol.PLCY_PROD_GRP_NAME,'Uncoded') 
																					AND solII.product_department_code         = pol.PLCY_PROD_DEPT_CD 
																					AND	ISNULL(solII.sub_product,'Uncoded')   = ISNULL(ATT_PLCY.POLICY_SUBPRODUCT,'Uncoded') 
																					AND ISNULL(solII.lob_code,'Uncoded')      = ISNULL(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN,'Uncoded') 
																					AND ISNULL(solII.actuarial_lob,'Uncoded') = ISNULL(ATT_PLCY.ACTUARIAL_LOB,'Uncoded') 
																					AND ISNULL(solII.US_business_type,'Uncoded')       = ISNULL(ATT_PLCY.US_BUSINESS_TYPE,'Uncoded') 
																					AND ISNULL(solII.transaction_ASLOB_code,'Uncoded') = ISNULL(MP_TASLOB.TRANSACTION_ASLOB_NAME,'Uncoded') 
																					AND ISNULL(solII.assumed_or_direct,'Uncoded')      = ISNULL(pol.ASSMD_DIRECT_NAME,'Uncoded')
																					/*AND COALESCE(solII.InceptionFrom, pol.INCEPT__1, '1 Jan 1900') <= COALESCE(pol.INCEPT__1, '1 Jan 1900')
																					AND COALESCE(solII.InceptionTo, pol.INCEPT__1, '1 Jan 1900') >= COALESCE(pol.INCEPT__1, '1 Jan 1900')*/
																					AND (COALESCE(pol.INCEPT__1, '1900-01-01') 
																						BETWEEN COALESCE(solII.InceptionFrom, '1900-01-01') AND COALESCE(solII.InceptionTo, '9999-12-31') )
			WHERE rs.accounting_period_date = @vdt_partition_date
				AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
			  AND rs.solvency_II_regulatory_key = -9999
 

			IF LEN(@nullMsg) > 0 
			BEGIN

				IF LEN(@nullMsg) > 0 SET @nullMsg = CONCAT(@nullMsg, CHAR(13), CHAR(10))

				IF @replaceNullWith9999 = 1
					SET @nullMsg = @nullMsg + 'NULL values were replaced with -9999.';
				ELSE
					SET @nullMsg = @nullMsg + 'Please fix SOL2KEY dictionaries and re-run the ' + @vs_process_name + ' proc before the end of the build.' + 
					CONCAT(CHAR(13), CHAR(10)) + 
					'Or run the ' + @vs_process_name + ' proc with paramenter 1 to update NULL(s) with -9999.';

				DECLARE @srvName VARCHAR(MAX)
				SELECT @srvName = @@SERVERNAME
				DECLARE @subj VARCHAR(MAX) = CONCAT(@srvName, ' - Sol 2 Key missed' )

				EXEC msdb.dbo.sp_send_dbmail
				   @profile_name='AWACGBL_EDW',
				   @recipients='Vladimir.Savchuk@awacexternal.com;Robert.McGonigle@awacservices.com;Satyamurthy.Nambikani@awac.com',
				   @body=@nullMsg,
				   @subject = @subj,
				   @body_format='TEXT'

			END
			---------------------------------------------------------
			/*Gather info for etl_controller*/                       
			SET @vn_rows_processed			= ROWCOUNT_BIG()
			SET @vn_last_processed_event_id = SCOPE_IDENTITY()
			SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP
			SELECT  @vn_max_event_id		= ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
								 
			SELECT  @vdt_data_datetime = ( SELECT   sql_date
										   FROM     etl.dbo.DAY
										   WHERE    today = 1
										 )    

			/*Update etl_controller:*/		           
            EXEC etl.dbo.update_etl_controller 
					@ps_process_name			= @vs_process_name,
                    @pn_rows_processed			= @vn_rows_processed,
                    @pdt_data_datetime			= @vdt_data_datetime,
                    @pdt_process_start_datetime	= @vdt_process_start_datetime,
                    @pdt_process_end_datetime	= @vdt_process_end_datetime,
                    @pn_error_number			= @vn_error, 
					@ps_comment					= NULL,
                    @pn_max_processed_event_id	= @vn_max_event_id                                                                                     
		                                                                        
            --COMMIT TRANSACTION 
            END TRY

            BEGIN CATCH        
                IF @@TRANCOUNT > 0 
				BEGIN
					ROLLBACK TRANSACTION ;
				END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading destination_table_name between '
										+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
										+ ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                /*Update etl_controller:*/
                EXEC etl.dbo.update_etl_controller 
						@ps_process_name			= @vs_process_name,
						@pn_rows_processed			= @vn_rows_processed,
						@pdt_process_start_datetime = @vdt_process_start_datetime,
						@pdt_data_datetime			= @vdt_data_datetime,
						@pdt_process_end_datetime	= @vdt_process_end_datetime,
						@pn_error_number			= @vn_error,
						@ps_comment					= @vs_user_message,
						@pn_max_processed_event_id	= @vn_max_event_id
            
                /*Log error in error_log table */
                EXEC etl.dbo.insert_error_log 
					@process_name	= @vs_process_name,
                    @object_name	= @vs_object_name,
                    @user_message	= @vs_user_message, @status = 0,
                    @remedy			= 'Contact EDW team'

                /*Raise error to SQL Agent*/
                SET @vs_user_message	= ERROR_MESSAGE() ;
                SET @vn_error_severity	= ERROR_SEVERITY() ;
                SET @vn_error_state		= ERROR_STATE() ;

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
            END CATCH
        END
