-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_AWW_05_Update_Affiliates_From_Master


CREATE PROCEDURE dbo.usp_AWW_05_Update_Affiliates_From_Master
AS /*************************************************************************************
	**		Name:	    [dbo].[USP_AWW_UPDATE]


	**		Desc:		Updating selective columns 
	**		
	**		Tables:		EDW_PREPROD.dbo.WHSUSR.RS_DIRECT_UNDERWRITING
	**					EDW_PREPROD.dbo.map_policy_direct 
	**	 				
	**
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		06/06/2013	Dipen Shah	    Initial Version
	**									Updated on 06/24/2013, Update for 
	**									EDW_PREPROD.dbo.ATT_PLCY_EDW,
										EDW_PREPROD.dbo.MAP_TRX_BRCH
										EDW_PREPROD.dbo.MAP_TRANSACTION_LOB
										was removed from SP
	**		08/29/2013	Vikram Bade	    In the Update of MAP_POLICY_DIRECT, added few additional columns 
										such as PROD_DEPT_CD which seem to be used by Accounting Treatments
										Also added the update to Affiliate Transactions in RS Direct Underwriting
										even if the master does not have any premium transactions.
	**		09/12/2013	Tom Quinn		Added Gray's actuarial LOB update
			12/20/2013	Gray			Altered actuarial lob update to use -9999 instead of Uncoded in join due to field size
			12/23/2014	Tom Quinn		Added Standalone logic
			11/05/2015	Gray Eastaugh	Altered logic for stand-alone T1 (US Business Type)  as existing logic is not correctly reflecting business type downstream
			1/5/2016	Tom Pickrell	Altered logic for updating all affiliates whose masters also have transactions, to update the current branch when the master has a branch change 
			2/9/2017	Tom Pickrell	Perfomance tune
			2/28/2022	Tom Pickrell	Only update RSDU for current partition date
	**		2025-05-09	Vl.Savchuk		DENG-59 Updating of RS_DIRECT_* records created by current build only
	****************************************************************************************/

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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    IF NOT EXISTS ( SELECT  1
                    FROM    dbo.sysobjects
                    WHERE   id = OBJECT_ID(N'[dbo].[usp_AWW_05_Update_Affiliates_From_Master]')
                            AND OBJECTPROPERTY(id, N'IsProcedure') = 1 )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN 
            BEGIN TRY 

                BEGIN TRANSACTION 

				DECLARE @vdt_partition_date DATETIME

				SELECT  @vdt_partition_date = current_partition_date
				FROM    EDW_PREPROD.dbo.partition_manager
				WHERE   table_name = 'ALL'

				DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
				DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@vdt_partition_date AS DATE))

-- att_plcy_nbr
                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     US_BUSINESS_TYPE = masterpols.MSTR_US_BUSINESS_TYPE ,
                        US_BUSINESS_TYPE_FLAG = masterpols.MSTR_US_BUSINESS_TYPE_FLAG
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                        INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                        INNER JOIN ( SELECT attp.PLCY_NBR AS MSTR_PLCY_NBR ,
                                            attp.US_BUSINESS_TYPE_FLAG AS MSTR_US_BUSINESS_TYPE_FLAG ,
                                            attp.US_BUSINESS_TYPE AS MSTR_US_BUSINESS_TYPE
                                     FROM   EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                                            INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                                     WHERE  MasterAffiliateFlag = 'M'
                                   ) masterpols ON masterpols.MSTR_PLCY_NBR = attp.MasterPolicyNumber
                WHERE   MasterAffiliateFlag = 'A'


--  Stand-Alone override for Business Type and Affiliate_T1_Code as this information doesn't come from source
                UPDATE  
					EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     
					US_BUSINESS_TYPE = SAP.BusinessTypeName,
                    US_BUSINESS_TYPE_FLAG = SAP.BusinessTypeCode
                FROM    
					EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP INNER JOIN 
					EDW_STAGING.dbo.STG_CBE_AWW_STANDALONE_T1 SAP ON ATTP.PLCY_NBR=SAP.PolicyNumber COLLATE database_default
                WHERE   
					MasterAffiliateFlag = 'S'

				-- GL_T1CODE update for processing to GL
                UPDATE  
					EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW
                SET     
					AFFILIATE_GL_T1CODE=SAP.AFFILIATE_GL_T1CODE
                FROM    
					EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW ATTP INNER JOIN 
					EDW_STAGING.dbo.STG_CBE_AWW_STANDALONE_T1 SAP ON ATTP.PLCY_NBR=SAP.PolicyNumber COLLATE database_default


-- update of EDW_PREPROD.dbo.map_policy_direct

                SELECT DISTINCT
                        attp.PLCY_NBR AS MSTR_PLCY_NBR ,
                        mpd.BRANCH_CD AS MSTR_BRANCH_CD ,
                        mpd.BRANCH_NAME MSTR_BRANCH_NAME ,
                        mpd.BRANCH AS MSTR_BRANCH ,
                        mpd.BRCH_GRP_NAME AS MSTR_Brch_GRP_NAME ,
                        mpd.BRCHGRP_CD AS MSTR_BRCHGRP_CD ,
                        mpd.BRCH_GRP AS MSTR_BRCH_GRP ,
                        mpd.PLCY_PROD_DEPT_CD AS MSTR_PLCY_PROD_DEPT_CD ,
                        mpd.PLCY_PROD_DEPT_NAME AS MSTR_PLCY_PROD_DEPT_NAME ,
                        mpd.PLCY_LOB_CD AS MSTR_PLCY_LOB_CD ,
                        mpd.PLCY_LOB_NAME AS MSTR_PLCY_LOB_NAME ,
                        mpd.PLCY_LOB AS MSTR_PLCY_LOB ,
                        mpd.PLCY_PROD_DEPT AS MSTR_PLCY_PROD_DEPT
				into #aww_mstr_data
                FROM   EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                       INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                WHERE  MasterAffiliateFlag = 'M'

                UPDATE  EDW_PREPROD.dbo.map_policy_direct
                SET     BRANCH_CD = masterpols.MSTR_BRANCH_CD ,
                        BRANCH_NAME = masterpols.MSTR_BRANCH_NAME ,
                        BRANCH = masterpols.MSTR_BRANCH ,
                        BRCH_GRP_NAME = masterpols.MSTR_Brch_GRP_NAME ,
                        BRCHGRP_CD = masterpols.MSTR_BRCHGRP_CD ,
                        BRCH_GRP = masterpols.MSTR_BRCH_GRP ,
                        PLCY_PROD_DEPT_CD = masterpols.MSTR_PLCY_PROD_DEPT_CD ,
                        PLCY_PROD_DEPT_NAME = masterpols.MSTR_PLCY_PROD_DEPT_NAME ,
                        PLCY_LOB_CD = masterpols.MSTR_PLCY_LOB_CD ,
                        PLCY_LOB_NAME = masterpols.MSTR_PLCY_LOB_NAME ,
                        PLCY_LOB = masterpols.MSTR_PLCY_LOB ,
                        PLCY_PROD_DEPT = masterpols.MSTR_PLCY_PROD_DEPT ,
                        PROD_DEPT_CD = masterpols.MSTR_PLCY_PROD_DEPT_CD ,
                        PROD_DEPT_NAME = masterpols.MSTR_PLCY_PROD_DEPT_NAME ,
                        LOB_CD = masterpols.MSTR_PLCY_LOB_CD ,
                        LOB_NAME = masterpols.MSTR_PLCY_LOB_NAME ,
                        LOB = masterpols.MSTR_PLCY_LOB ,
                        PROD_DEPT = masterpols.MSTR_PLCY_PROD_DEPT
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                        INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                        INNER JOIN #aww_mstr_data masterpols ON masterpols.MSTR_PLCY_NBR = attp.MasterPolicyNumber
                WHERE   MasterAffiliateFlag = 'A'

-- update of EDW_PREPROD.dbo.map_policy_direct Standalone

                SELECT DISTINCT
                        PolicyNumber ,
                        MasterPolicyNumber COLLATE Latin1_General_CI_AI MSTR_PLCY_NBR ,
                        MasterBranchCode ,
                        atb.BE_NAME AS BRANCH_NAME ,
                        atb.BRANCH_CD AS BRANCH_CD ,
                        atb.BE_ID AS BRANCH ,
                        usb.SUNBranch ,
                        usb.BranchGroup Brch_GRP_NAME ,
                        bg.BRCHGRP_CD ,
                        bg.BE_ID BRCH_GRP
				into #aww_standalone_data
                FROM   EDW_Staging.dbo.STG_CBE_AWW aww
                       INNER JOIN EDW_PREPROD.dbo.ATT_BRANCH atb ON atb.BRANCH_CD = aww.MasterBranchCode COLLATE Latin1_General_CI_AI AND atb.END_DATE = '12/31/9999'
                       LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings usb ON usb.SUNBranch = aww.MasterBranchCode
                       LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_BRCH_GRP bg ON bg.BE_NAME = usb.BranchGroup COLLATE Latin1_General_CI_AI AND bg.END_DATE = '12/31/9999'
                WHERE  TypeAWW = 'S'

                UPDATE  EDW_PREPROD.dbo.map_policy_direct
                SET     BRANCH_CD = masterpols.BRANCH_CD ,
                        BRANCH_NAME = masterpols.BRANCH_NAME ,
                        BRANCH = masterpols.BRANCH ,
                        BRCH_GRP_NAME = masterpols.Brch_GRP_NAME ,
                        BRCHGRP_CD = masterpols.BRCHGRP_CD ,
                        BRCH_GRP = masterpols.BRCH_GRP
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                        INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                        INNER JOIN #aww_standalone_data masterpols ON masterpols.MSTR_PLCY_NBR = attp.MasterPolicyNumber
                WHERE   MasterAffiliateFlag = 'S'


-- update for WHSUSR.RS_DIRECT_UNDERWRITING for all affilites whose masters also have transactions
                SELECT 
                                            attp.PLCY_NBR AS MSTR_PLCY_NBR ,
											mpd.policy_source ,
                                            mpd.PLCY_PROD_DEPT_CD AS MSTR_PLCY_PROD_DEPT_CD ,
                                            mpd.PLCY_PROD_DEPT_NAME AS MSTR_PLCY_PROD_DEPT_NAME ,
                                            rs.REINSDESIGNATIONCODE1 AS MSTR_REINSDESIGNATIONCODE1 ,
                                            rs.REINSDESIGNATIONCODE2 AS MSTR_REINSDESIGNATIONCODE2 ,
                                            mmtl.BE_ID AS TXN_LOB_BE_ID ,
                                            mmtl.TRANSACTION_LINE_OF_BUSIN AS TXN_LOB_CD ,
                                            mmtl.TRANSACTION_LOB AS TXN_LOB ,
                                            mmtl.TRANSACTION_LOB_NAME AS TXN_LOB_NAME ,
											rs.BUSINESSTYPECODE ,
                                            rs.TXN_BRCH_OID ,
											sum(rs.premium) as premium 
                INTO #aww_mstr
                                     FROM   EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                                            INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                                            INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                                            INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB mmtl ON mmtl.TRANSACTION_LINE_OF_BUSIN = PLCY_LOB_CD
                                     WHERE  attp.MasterAffiliateFlag = 'M' and rs.premium <> 0
									 group by
									        attp.PLCY_NBR ,
											mpd.policy_source ,
                                            mpd.PLCY_PROD_DEPT_CD ,
                                            mpd.PLCY_PROD_DEPT_NAME ,
                                            rs.REINSDESIGNATIONCODE1 ,
                                            rs.REINSDESIGNATIONCODE2 ,
                                            mmtl.BE_ID ,
                                            mmtl.TRANSACTION_LINE_OF_BUSIN ,
                                            mmtl.TRANSACTION_LOB ,
                                            mmtl.TRANSACTION_LOB_NAME ,
											rs.BUSINESSTYPECODE ,
                                            rs.TXN_BRCH_OID

               select a.*,(select max(rs.transaction_date) from EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                			INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs on rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                			where mpd.plcy_nbr = a.MSTR_PLCY_NBR and
							    mpd.policy_source = a.policy_source and
                				rs.TXN_BRCH_OID = a.TXN_BRCH_OID and
                				isnull(rs.REINSDESIGNATIONCODE1,'*') = isnull(a.MSTR_REINSDESIGNATIONCODE1,'*') and
                				isnull(rs.REINSDESIGNATIONCODE2,'*') = isnull(a.MSTR_REINSDESIGNATIONCODE2,'*') and
                				rs.premium <> 0) as transdate
                into #aww_mstr_final
                from #aww_mstr a

                UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
                SET     TRANSACTION_LOB_OID = masterpols.TXN_LOB_BE_ID ,
                        TXN_PROD_DEPT_CD = masterpols.MSTR_PLCY_PROD_DEPT_CD ,
                        TXN_PROD_DEPT_NM = masterpols.MSTR_PLCY_PROD_DEPT_NAME ,
                        BUSINESSTYPECODE = masterpols.BUSINESSTYPECODE ,
                        REINSDESIGNATIONCODE1 = masterpols.MSTR_REINSDESIGNATIONCODE1 ,
                        REINSDESIGNATIONCODE2 = masterpols.MSTR_REINSDESIGNATIONCODE2 ,
                        TXN_BRCH_OID = masterpols.TXN_BRCH_OID
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                        INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                        INNER JOIN #aww_mstr_final masterpols
							ON masterpols.MSTR_PLCY_NBR = attp.MasterPolicyNumber and
							   masterpols.premium = (select max(a.premium) from #aww_mstr_final a where a.MSTR_PLCY_NBR = masterpols.MSTR_PLCY_NBR) and
							   masterpols.transdate = (select max(b.transdate) from #aww_mstr_final b where b.MSTR_PLCY_NBR = masterpols.MSTR_PLCY_NBR and b.premium = masterpols.premium)
                WHERE   ATTP.MasterAffiliateFlag = 'A' and rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )

-- update for WHSUSR.RS_DIRECT_UNDERWRITING for all affilites whose masters DO NOT have transactions
-- In this case, we cannot update certain values such as RD Codes or TXN Branch Codes

               SELECT DISTINCT
                       attp.PLCY_NBR AS MSTR_PLCY_NBR ,
                       mpd.PLCY_PROD_DEPT_CD AS MSTR_PLCY_PROD_DEPT_CD ,
                       mpd.PLCY_PROD_DEPT_NAME AS MSTR_PLCY_PROD_DEPT_NAME ,
                       mmtl.BE_ID AS TXN_LOB_BE_ID ,
                       mmtl.TRANSACTION_LINE_OF_BUSIN AS TXN_LOB_CD ,
                       mmtl.TRANSACTION_LOB AS TXN_LOB ,
                       mmtl.TRANSACTION_LOB_NAME AS TXN_LOB_NAME
               INTO #aww_mstr_no_trx
               FROM EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                       INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                       LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                       INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB mmtl ON mmtl.TRANSACTION_LINE_OF_BUSIN = PLCY_LOB_CD
               WHERE MasterAffiliateFlag = 'M' AND rs.DIRECT_MSTR_PLCY_OID IS NULL

               UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
               SET     TRANSACTION_LOB_OID = masterpols.TXN_LOB_BE_ID ,
                       TXN_PROD_DEPT_CD = masterpols.MSTR_PLCY_PROD_DEPT_CD ,
                       TXN_PROD_DEPT_NM = masterpols.MSTR_PLCY_PROD_DEPT_NAME
               FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW ATTP
                       INNER JOIN EDW_PREPROD.dbo.map_policy_direct MPD ON MPD.mstr_plcy_cd = attp.mstr_plcy_cd
                       INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                       INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH mtb ON mtb.BE_ID = rs.TXN_BRCH_OID AND mtb.END_DATE = '12/31/9999'
                       INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB mtl ON mtl.BE_ID = rs.TRANSACTION_LOB_OID AND mtl.END_DATE = '12/31/9999'
                       LEFT OUTER JOIN #aww_mstr_no_trx masterpols ON masterpols.MSTR_PLCY_NBR = attp.MasterPolicyNumber
               WHERE   MasterAffiliateFlag = 'A' AND rs.TXN_PROD_DEPT_CD <> masterpols.MSTR_PLCY_PROD_DEPT_CD and rs.accounting_period_date = @vdt_partition_date
					AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )

-- update RS transaction branch for STANDALONE Policies
-- from MAP_POLICY_DIRECT
                UPDATE  rs
                SET     TXN_BRCH_OID = mtb_new.BE_ID
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW aff ON aff.PLCY_NBR = mpd.PLCY_NBR
                        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
  -- get nex txn branch from mpd branch
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH mtb_new ON mpd.BRANCH_CD = mtb_new.TXN_BRCH_CD
                                                              AND mtb_new.END_DATE = '12/31/9999'
                WHERE   1 = 1
                        AND attp.MasterAffiliateFlag = 'S' and rs.accounting_period_date = @vdt_partition_date
						AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	
	-- Gray Eastaugh - Actuarial LOB update
                UPDATE  edw_preprod.dbo.att_plcy_edw
                SET     ACTUARIAL_LOB = ISNULL(actuarialLOB, 'Uncoded')
                FROM    edw_preprod.dbo.att_plcy_edw att_plcy
                        INNER JOIN edw_preprod.dbo.map_policy_direct pol ON att_plcy.mstr_plcy_cd = pol.mstr_plcy_cd
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW Aff ON att_plcy.PLCY_NBR = aff.plcy_nbr
                        LEFT OUTER JOIN ( SELECT    *
                                          FROM      edw_staging.dbo.stg_cbe_policy_act_lob
                                          WHERE     ISNULL(MasterAffiliateFlag,
                                                           '') IN ( 'M', 'A',
                                                              'S' )
                                        ) act_lob ON pol.branch_cd = act_lob.BranchCode COLLATE database_default
                                                     AND pol.insrd_cd = act_lob.InsurerCode COLLATE database_default
                                                     AND pol.PLCY_PROD_GRP_NAME = act_lob.ProductGroupName COLLATE database_default
                                                     AND pol.PLCY_PROD_DEPT_NAME = act_lob.ProductDepartmentName COLLATE database_default
                                                     AND pol.PLCY_PROD_SECT_NAME = act_lob.SectionName COLLATE database_default
                                                     AND pol.PLCY_COV_TYPE_NAME = act_lob.PolicyCoverageType COLLATE database_default
                                                     AND ISNULL(att_plcy.masteraffiliateflag,
                                                              '-9999') = ISNULL(act_lob.MasterAffiliateFlag,
                                                              '-9999') COLLATE database_default
                                                     AND ISNULL(aff.affiliate_branch_cd,
                                                              'Uncoded') = ISNULL(act_lob.affiliate_branch_cd,
                                                              'Uncoded') COLLATE database_default
                WHERE   pol.PLCY_PROD_SECT_NAME <> 'Not classified at this level'
                        AND att_plcy.AwwFlag = 'Y'

/*Gather info for etl_controller*/			
       
                SET @vn_rows_processed = ROWCOUNT_BIG()
                SET @vn_last_processed_event_id = SCOPE_IDENTITY()
                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                                  @vn_max_event_id)
                                         
                SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                               FROM     etl.dbo.DAY
                                               WHERE    today = 1
                                             )    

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
                        ROLLBACK TRANSACTION;
                    END

                SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

                SET @vs_user_message = 'Error: Loading destination_table_name between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH	

        END

