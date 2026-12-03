-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_Claim


CREATE PROCEDURE SSIS.usp_STG_Lookup_Tables_Build_Claim
AS 

  /*****************************************************************************
   **  Name:  SSIS.usp_STG_Lookup_Tables_Build_Claim
   *****************************************************************************
   **  Date:       Author:          Description:
   **  ----------  ---------------  --------------------------------------------
   **  07/24/2009  rmotiani
   **  11/02/2010  rmotiani         removed all lloyds lookup tables and put them in seperate stored procs
   **  12/28/12    rmm              proc template
   **  1/14/13     gray             Update to storm report table to include insurer code and insurer name fields.
   **  1/30/13     tap              Performance tune
   **  4/8/2014    tq               Add Network Adjusters
   **  2018-02-16  KB               Refactored Network Adjusters load to an external load proc in EDW_PREPROD
   **                               to co-locate the loading proc in the same database as the target table.
   **  2021-09-28  Stuart Steedman  SD-165872 changed schema from dbo to cognos for ATT table
   **
   *****************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_HANDLER
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_STATUS
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_ACTIONCODE
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_LEVEL1CAT
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_LEVEL2CAT
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_CAUSEOFLOSS
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_TYPE
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIMANT
			TRUNCATE TABLE edw_preprod.dbo.LOOKUP_CLAIM_CREATOR
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_CLAIM_CESSIONS
			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_CLAIM_STORM			

			-- 1 Claim Handler
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_HANDLER
	( [Claim Handler NAME]
	, [Claim Handler Code]
	)
SELECT DISTINCT
	BE_NAME AS [Claim Handler Name]
						  , CLM_HNDLR_CD AS [Claim Handler Code]
FROM edw_preprod.cognos.ATT_CLM_HNDLR
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'



			-- 2 Claim Status
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_STATUS
	( [Claim Status NAME]
	, [Claim Status Code]
	)
SELECT DISTINCT
	BE_NAME AS [Claim Status Name]
						  , CLM_STATUS_CD AS [Claim Status Code]
FROM edw_preprod.cognos.ATT_CLM_STAT
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'



			-- 3 Action Code
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_ACTIONCODE
	( [Action Code NAME]
	, [Action Code]
	)
SELECT DISTINCT
	BE_NAME AS [Action Code Name]
						  , SUBSTRING(ACTN_CD , 3 , 1) AS [Action Code]
FROM edw_preprod.cognos.ATT_ACTN
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'




			-- 4 Level 1 Cat
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_LEVEL1CAT
	( [Level 1 Cat NAME]
	, [Level 1 Cat Code]
	)
SELECT DISTINCT
	BE_NAME AS [Level 1 Cat Name]
						  , LVL1_CAT_CD AS [Level 1 Cat Code]
FROM edw_preprod.cognos.ATT_LVL1_CAT
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'



			-- 4a level 2 cat
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_LEVEL2CAT
	( [Level 2 Cat NAME]
	, [Level 2 Cat Code]
	)
SELECT DISTINCT
	BE_NAME AS [Level 2 Cat Name]
						  , LVL2_CAT_CD AS [Level 2 Cat Code]
FROM edw_preprod.cognos.ATT_LVL2_CAT
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'




			-- 5 Cause of Loss
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_CAUSEOFLOSS
	( [Cause of Loss NAME]
	, [Cause of Loss Code]
	)
SELECT DISTINCT
	BE_NAME AS [Cause of Loss Name]
						  , LOSS_CAUSE_CD AS [Cause of Loss Code]
FROM edw_preprod.cognos.ATT_LOSS_CAUSE
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'



			-- 6 Claim Type
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_TYPE
	( [Claim Type NAME]
	, [Claim Type Code]
	)
SELECT DISTINCT
	BE_NAME AS [Claim Type Name]
						  , CLM_TYPE_CD AS [Claim Type Code]
FROM edw_preprod.cognos.ATT_CLM_TYP
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'





			-- 7 Claimant
			INSERT  edw_preprod.dbo.LOOKUP_CLAIMANT
	( [CLAIMANT_BE]
	, [Claimant NAME]
	, [Claimant Code]
	)
SELECT DISTINCT
	BE_ID AS CLAIMANT_BE
						  , BE_NAME AS [Claimant Name]
						  , CLMT_CODE AS [Claimant Code]
FROM edw_preprod.cognos.ATT_CLAIMANT
WHERE   END_DATE = '12/31/9999' AND BE_NAME <> 'Not classified at this level'




			-- 8 Claim Creator
			INSERT  edw_preprod.dbo.LOOKUP_CLAIM_CREATOR
	( ClaimMasterRef
	, ClaimMasterCode
	, EntryDate
	, ClaimName
	, EntryUserCode
	, EntryUserName
	)
SELECT RTRIM(LTRIM(ZKFA.FAFAMR)) AS ClaimMasterRef
						  , RTRIM(LTRIM(ZKS1.S1FANO)) AS ClaimMasterCode
						  , CONVERT(DATETIME , ( LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , ZKS1.S1DJD1) ,
																		  2 , 6))) , 4) ,
													  2) + '/' + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , ZKS1.S1DJD1) ,
																		  2 , 6))) , 2) + '/20' + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9) , ZKS1.S1DJD1) ,
																		  2 , 6))) , 2) )) AS EntryDate
						  , RTRIM(LTRIM(ZKFA.FAFATL)) AS ClaimName
						  , RTRIM(LTRIM(ZKS1.S1USER)) AS EntryUserCode
						  , RTRIM(LTRIM(ZASR.SRNAME)) AS EntryUserName
FROM src_genius_db.dbo.ZKS1DF00_ClaimFinaliseReopenLog ZKS1
	INNER JOIN src_genius_db.dbo.ZKFADF00_ClaimMaster ZKFA ON ZKS1.S1FANO = ZKFA.FAFANO
	INNER JOIN src_genius_db.dbo.ZASRDF00_User ZASR ON ZKS1.S1USER = ZASR.SRUSER
WHERE   ( ZKS1.S1S1FR = 'C' )



			INSERT  INTO EDW_PREPROD.dbo.LOOKUP_CLAIM_CREATOR
	( ClaimMasterRef
	, ClaimMasterCode
	, EntryDate
	, ClaimName
	, EntryUserCode
	, EntryUserName
	)
SELECT cc.claimno
						  , ISNULL(clm.clm_cd , cc.claimno) AS clm_cd
						  , cc.add_date
						  , ISNULL(clm.CLM_NAME , cc.claimno) AS clm_nm
						  , cc.adduserid
						  , cc.addusername
FROM SRC_DRW_DB.dbo.V_EDW_CLAIM_CREATED cc -- 31200
	LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW clm ON cc.claimno = clm.CLM_MSTR_REF COLLATE database_default ;





			--- LOOKUP CLAIM CESSIONS
			INSERT  INTO EDW_PREPROD.dbo.LOOKUP_CLAIM_CESSIONS
	( ClaimMasterReference
	, RIPolicyNumber
	, DirectPolicyNumber
	, RIAttachmentSequence
	, CessionPercentage
	, MasterPolicyCode
	, SectionDetailSequence
	)
SELECT DISTINCT
	ClaimMasterReference
						  , RIPolicyNumber
						  , DirectPolicyNumber
						  , RIAttachmentSequence
						  , CessionPercentage
						  , MasterPolicyCode
						  , SectionDetailSequence
FROM ( 				SELECT DISTINCT
			ZKFA.FAFAMR AS ClaimMasterReference
									  , ZUMA_RI.MAPORF AS RIPolicyNumber
									  , ZUMA_Direct.MAPORF AS DirectPolicyNumber
									  , ZURI.RIRIAQ AS RIAttachmentSequence
									  , ZURI.RIRICP AS CessionPercentage
									  , LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ)) AS MasterPolicyCode
									  , LTRIM(RTRIM(ZURI.RISDSQ)) AS SectionDetailSequence
		FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment ZURI
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_Direct ON ZURI.RIMANU = ZUMA_Direct.MAMANU AND ZURI.RIMASE = ZUMA_Direct.MAMASE
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_RI ON ZURI.RIRIMN = ZUMA_RI.MAMANU AND ZURI.RIRIMS = ZUMA_RI.MAMASE ON ZKFB.FBFBMN = ZURI.RIMANU AND ZKFB.FBFBMS = ZURI.RIMASE AND ZKFB.FBFBSS = ZURI.RIRKRS AND ZKFB.FBFBSD = ZURI.RISDSQ
		WHERE     ( LEN(LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ))) = 17 )
	UNION ALL
		SELECT DISTINCT
			ZKFA.FAFAMR AS ClaimMasterReference
									  , ZUMA_RI.MAPORF AS RIPolicyNumber
									  , ZUMA_Direct.MAPORF AS DirectPolicyNumber
									  , ZURI.RIRIAQ AS RIAttachmentSequence
									  , ZURI.RIRICP AS CessionPercentage
									  , LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ)) AS MasterPolicyCode
									  , LTRIM(RTRIM(ZURI.RISDSQ)) AS SectionDetailSequence
		FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment ZURI
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_Direct ON ZURI.RIMANU = ZUMA_Direct.MAMANU AND ZURI.RIMASE = ZUMA_Direct.MAMASE
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_RI ON ZURI.RIRIMN = ZUMA_RI.MAMANU AND ZURI.RIRIMS = ZUMA_RI.MAMASE ON ZKFB.FBFBMN = ZURI.RIMANU AND ZKFB.FBFBMS = ZURI.RIMASE AND ZKFB.FBFBSS = ZURI.RIRKRS AND ZKFB.FBFBSD = ZURI.RISDSQ
		WHERE     ( LEN(LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ))) = 14 )
	UNION ALL
		SELECT DISTINCT
			ZKFA.FAFAMR AS ClaimMasterReference
									  , ZUMA_RI.MAPORF AS RIPolicyNumber
									  , ZUMA_Direct.MAPORF AS DirectPolicyNumber
									  , ZURI.RIRIAQ AS RIAttachmentSequence
									  , ZURI.RIRICP AS CessionPercentage
									  , LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ)) AS MasterPolicyCode
									  , '000' AS SectionDetailSequence
		FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment ZURI
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_Direct ON ZURI.RIMANU = ZUMA_Direct.MAMANU AND ZURI.RIMASE = ZUMA_Direct.MAMASE
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_RI ON ZURI.RIRIMN = ZUMA_RI.MAMANU AND ZURI.RIRIMS = ZUMA_RI.MAMASE ON ZKFB.FBFBMN = ZURI.RIMANU AND ZKFB.FBFBMS = ZURI.RIMASE AND ZKFB.FBFBSS = ZURI.RIRKRS
		WHERE     ( LEN(LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ))) = 11 )
	UNION ALL
		SELECT DISTINCT
			ZKFA.FAFAMR AS ClaimMasterReference
									  , ZUMA_RI.MAPORF AS RIPolicyNumber
									  , ZUMA_Direct.MAPORF AS DirectPolicyNumber
									  , ZURI.RIRIAQ AS RIAttachmentSequence
									  , ZURI.RIRICP AS CessionPercentage
									  , LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ)) AS MasterPolicyCode
									  , '000' AS SectionDetailSequence
		FROM SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA
			INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB ON ZKFA.FAFANO = ZKFB.FBFANO
			INNER JOIN SRC_GENIUS_DB.dbo.ZURIDF00_RIAttachment ZURI
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_Direct ON ZURI.RIMANU = ZUMA_Direct.MAMANU AND ZURI.RIMASE = ZUMA_Direct.MAMASE
			INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA_RI ON ZURI.RIRIMN = ZUMA_RI.MAMANU AND ZURI.RIRIMS = ZUMA_RI.MAMASE ON ZKFB.FBFBMN = ZURI.RIMANU AND ZKFB.FBFBMS = ZURI.RIMASE
		WHERE     ( LEN(LTRIM(RTRIM(ZURI.RIMANU)) + LTRIM(RTRIM(ZURI.RIMASE)) + LTRIM(RTRIM(ZURI.RIRKRS)) + LTRIM(RTRIM(ZURI.RISDSQ)) + LTRIM(RTRIM(ZURI.RICVSQ))) = 9 )
							) t1






			INSERT  EDW_PREPROD.dbo.LOOKUP_CLAIM_STORM
	( [Branch Group NAME]
	, [Branch NAME]
	, [Product Department NAME]
	, [Section NAME]
	, PUC
	, AuthStatusCode
	, ReportingDate
	, [Catastrophe Year Code]
	, [Date Of Loss FROM]
	, [Catastrophe Code]
	, [Catastrophe NAME]
	, [Gross Loss ALAE Paid USD]
	, [Gross Loss ALAE Reserve USD]
	, [Net Loss ALAE Paid USD]
	, [Net Loss ALAE Reserve USD]
	, [Insured Code]
	, [Insured NAME]
	)
SELECT POL.BRCH_GRP_NAME [Branch Group Name]
						  , POL.BRANCH_NAME [Branch Name]
						  , POL.PLCY_PROD_DEPT_NAME [Product Department Name]
						  , POL.PLCY_PROD_SECT_NAME [Section Name]
						  , POL.PLCY_PUC_NAME AS PUC
						  , AST.AUTH_STATUS_CD AS [AuthStatusCode]
						  , REPDATE.K2PERIOD_OF_TIME AS ReportingDate
						  , CASE WHEN CLM.LVL1_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CAST(YEAR(CLM.DT_LOSS_FROM) AS VARCHAR(4)) + ' - ' + CAST(CLM.LVL1_CAT_CD AS VARCHAR(30))
								 WHEN CLM.LVL2_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CAST(YEAR(CLM.DT_LOSS_FROM) AS VARCHAR(4)) + ' - ' + CAST(CLM.LVL2_CAT_CD AS VARCHAR(30))
								 WHEN CLM.LVL3_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CAST(YEAR(CLM.DT_LOSS_FROM) AS VARCHAR(4)) + ' - ' + CAST(CLM.LVL3_CAT_CD AS VARCHAR(30))
							END [Catastrophe Year Code]
						  , CAST(YEAR(CLM.DT_LOSS_FROM) AS VARCHAR(4)) AS [Date Of Loss From]
						  , CASE WHEN CLM.LVL1_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL1_CAT_CD
								 WHEN CLM.LVL2_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL2_CAT_CD
								 WHEN CLM.LVL3_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL3_CAT_CD
							END [Catastrophe Code]
						  , CASE WHEN CLM.LVL1_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL1_CAT_NAME
								 WHEN CLM.LVL2_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL2_CAT_NAME
								 WHEN CLM.LVL3_CAT_CD NOT IN ( '-9999' ,
															   'Not classified at this level' )
								 THEN CLM.LVL3_CAT_NAME
							END [Catastrophe Name]
						  , RS.CLM_PD_USD AS [Gross Loss ALAE Paid USD]
						  , RS.CLM_RES_USD AS [Gross Loss ALAE Reserve USD]
						  , RS.CLM_PD_GR_USD AS [Net Loss ALAE Paid USD]
						  , RS.CLM_RES_USD + RS.CLM_RES_RI_USD AS [Net Loss ALAE Reserve USD]
						  , POL.INSRD_CD AS [Insured Code]
						  , POL.INSRD_NAME AS [Insured Name]
FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL
	INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON POL.BE_ID = CLM.MSTR_PLCY_PARENT
	INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS ON CLM.BE_ID = CLM_SECT_OID
	INNER JOIN EDW_PREPROD.dbo.MAP_AUTH_STATUS AST ON RS.AUTH_STATUS_OID = AST.BE_ID
	INNER JOIN EDW_PREPROD.dbo.MAP_TIME REPDATE ON RS.REPORTING_DAY__OID = REPDATE.BE_ID
	INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI RI ON RS.CEDED_MSTR_PLCY_OID = RI.BE_ID
WHERE   CLM.END_DATE = '12/31/9999' AND AST.END_DATE = '12/31/9999' AND REPDATE.END_DATE = '12/31/9999' AND RI.PLCY_NBR <> 'NET_AWAU_04' AND RI.PLCY_NBR <> 'NET_NUIC_04'

					-- NETWORK ADJUSTERS					
					EXEC EDW_PREPROD.dbo.usp_load_LOOKUP_NETWORK_ADJUSTERS



		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date
	FROM etl.dbo.DAY
	WHERE today = 1)    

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


