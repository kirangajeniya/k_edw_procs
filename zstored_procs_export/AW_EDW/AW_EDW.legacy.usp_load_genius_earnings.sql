-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_genius_earnings


CREATE PROCEDURE legacy.usp_load_genius_earnings
AS 

/*
 *	Name:			SP.  AW_EDW.legacy.usp_load_genius_earnings
 *	Author:			Neil Reilly
 *	Date:			2011-05-07
 *	Description:	
 *	Revision:		2/7/12  - GRAY -			changed the Net Earned Premium calc
 *	         		2/9/12  - T.Pickrell -		Update for dragon earnings being calculated in EDW, change amount fields to money
 *	         		7/13/12 - T.Pickrell -		Update to fix policies not being 100% fully earned when expired
 *	         		8/29/12 - T.Pickrell -		Add transaction lob and product dept codes, add CededPolicyName
 *	         		1/30/13 - T.Pickrell -		Performance tune
 *	         		2/7/13  - T.Pickrell -		Change proc to build genius earnings in a new table and then replace old table when earnings is built
 *	         		2/25/13  - T.Pickrell -		Add solvency_II_regulatory_key
 *	         		4/19/13  - T.Pickrell -		Add EXP_DATE_GEN_WARRANTIES
 *	         		6/19/13  - T.Pickrell -		Add fields for Allied Worldwide
 *	         		12/11/13 - T.Pickrell -		Added CededPolicyType
 *	         		7/29/14	 - T.Pickrell -		Added YOA
 *	         		12/17/14 -  T.Pickrell -	Add subject premium columns
 *	         		6/30/15  -  T.Pickrell -	Update for new fields for the Sun upgrade
 *	         		10/29/15 I.Edwin -		Added two original currency amount columns (BROKERAGE & AWAC_RI_OVERRIDE)
 *	         		03/22/16 I.Edwin -		Three new columns added (REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2, ORIGN_BRKR_CD)
 *	         		9/27/16  -  T.Pickrell - Add TransactionREVCD
 *	         		11/4/16  -  T.Pickrell - Only load earnings table for acct periods > last earnings acct period loaded in reins_summary_totals_acctg table
 *	         		3/3/17   -  T.Pickrell - Add GD8
 *					3/25/21	 - G. Eastaugh		Add actuarial lob mapping for AsiaPac policies (L01 = AOZ, ASC, AHC)
 *	         		11/16/2022	V.Savchuk  - master & ceeded policy be_id
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50),
        @v_summary_data_found INT = 0 ,
        @v_start_period VARCHAR(8) = '1900/01'

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

        SELECT @v_start_period=etlData
            FROM EDW_Staging.dbo._ETLControl
            where etlKey = 'CededEarningsBuiltPeriod'

        DELETE FROM aw_edw.legacy.genius_earnings
            WHERE AccountingPeriod > @v_start_period

		INSERT INTO aw_edw.legacy.genius_earnings
				   ([Policy Number]
				   ,[AccountingPeriod]
				   ,[Accounting Period Date]
				   ,[OriginalCurrencyCode]
				   ,[Branch]
				   ,[TransactionBranchCode]
				   ,[CededPolicyNumber]
				   ,[CededPolicyName]
				   ,[TransactionASLOB]
				   ,[AssumedDirectFlag]
				   ,[RiskLocationState]
				   ,[RiskLocationStateCode]
				   ,[RiskLocationCountry]
				   ,[TransactionInsurerCode]
				   ,[TransactionInsurerName]
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Premium (USD)]
				   ,[Premium (Original)]
				   ,[Ceded Premium (USD)]
				   ,[PremiumPlusCeded]
				   ,[Net Premium (USD)]
				   ,[Ceded Net Premium (USD)]
				   ,[Ceding Commission (USD)]
				   ,[Brokerage (USD)]
				   ,[Ceded Brokerage (USD)]
				   ,[Commission (USD)]
				   ,[Commission (Original)]
				   ,[Ceded Commission (USD)]
				   ,[Acquisition Cost (USD)]
				   ,[Acquisition Cost (Original)]
				   ,[Ceded Acquisition Cost (USD)]
				   ,[AWAC RI Override (USD)]
				   ,[Ceded AWAC RI Override (USD)]
				   ,[Ceded Tax (USD)]
				   ,[Ceded Premium Tax Deduction (USD)]
				   ,[Earned Acquisition Cost (USD)]
				   ,[Earned Ceded Acquisition Cost (USD)]
				   ,[Earned Acquisition Cost (Original)]
				   ,[Earned Ceded Acquisition Cost (Original)]
				   ,[Ceded Premium (Original)]
				   ,[Ceded Net Premium (Original)]
				   ,[Ceded Acquisition Cost (Original)]
				   ,[Ceding Commission (Original)]
				   ,[Policy Type]
				   ,[Inception Date]
				   ,[Policy Status]
				   ,[Expiry Date]
				   ,[Product Group Name]
				   ,[Product Department Name]
				   ,[Product Department Code]
				   ,[Section Name]
				   ,[PUC]
				   ,[PUC Code]
				   ,[Policy Coverage Type Code]
				   ,[Policy Coverage Type]
				   ,[Broker Code]
				   ,[Broker Name]
				   ,[Assured Name]
				   ,[Assured DBNumber]
				   ,[Assured Country]
				   ,[Assured Region]
				   ,[Assured State]
				   ,[Underwriter Name]
				   ,[Reassured Name]
				   ,[Assured RPII Flag]
				   ,[Broker RPII Flag]
				   ,[Reassured RPII Flag]
				   ,[RPII Accounting Gross Premium (USD)]
				   ,[RPII 2004 Accounting Gross Premium (USD)]
				   ,[RPII Accounting Gross Ceded Premium (USD)]
				   ,[RPII 2004 Accounting Gross Ceded Premium (USD)]
				   ,[RPII Accounting Net Premium (USD)]
				   ,[RPII 2004 Accounting Net Premium (USD)]
				   ,[RPII Accounting Earned Premium (USD)]
				   ,[RPII 2004 Accounting Earned Premium (USD)]
				   ,[RPII Accounting Earned Ceded Premium (USD)]
				   ,[RPII 2004 Accounting Earned Ceded Premium (USD)]
				   ,[RPII Accounting Net Earned Ceded Premium (USD)]
				   ,[RPII 2004 Accounting Net Earned Ceded Premium (USD)]
				   ,[Occurrence Limit (USD)]
				   ,[Occurrence Part Of (USD)]
				   ,[Occurrence Attachment (USD)]
				   ,[Participant Code]
				   ,[Participant Name]
				   ,[PolicySectionDetailCode]
				   ,[Net Earned Premium (USD)]
				   ,[AdjAccountPeriod]
				   ,[ICP]
				   ,[RIPolicySectionDetailCode]
				   ,[ICP_Flag]
				   ,[USBusinessType]
				   ,[RIPolicySectionName]
				   ,[TransactionICPFlag]
				   ,[TransactionICP]
				   ,[LOB_CD]
				   ,[LOB_NAME]
				   ,[BRKRGRP_NAME]
				   ,[BRKRGRP_CD]
				   ,[PolicySource]
				   ,[BranchGroup]
				   ,[ActuarialLOB]
				   ,[AssuredNAICCode]
				   ,[PolicySubProduct]
				   ,[solvency_II_regulatory_key]
				   ,[EXP_DATE_GEN_WARRANTIES]
				   ,[AwwFlag]
				   ,[MasterAffiliateFlag]
				   ,[MasterPolicyNumber]
				   ,[AFFILIATE_BUSINESSTYPE]
				   ,[AFFILIATE_BUSINESSTYPE_NAME]
				   ,[AFFILIATE_BRANCH]
				   ,[AFFILIATE_BRANCH_CD]
				   ,[AFFILIATE_BRANCH_NAME]
				   ,[AFFILIATE_DEPT]
				   ,[AFFILIATE_DEPT_CD]
				   ,[AFFILIATE_DEPT_NAME]
				   ,[AFFILIATE_BRCH_GROUP]
				   ,[Affiliate_Branch_Group_CD]
				   ,[AFFILIATE_BRANCH_GROUP_NAME]
				   ,[AFFILIATE_PLCY_LOB]
				   ,[AFFILIATE_PLCY_LOB_CD]
				   ,[AFFILIATE_PLCY_LOB_NAME]
				   ,[AFFILIATE_GL_T1CODE]
				   ,[CededPolicyType]
				   ,[YOA]
				   ,[SUBJECTPREMIUM]
				   ,[SUBJECTPREMIUM_ORIG]
				   ,[MBU]
				   ,[L01]
				   ,[L02]
				   ,[L03]
				   ,[L04]
				   ,[L05]
				   ,[L06]
				   ,[L07]
				   ,[L08]
				   ,[L09]
				   ,[L10]
				   ,[GD1]
				   ,[GD8]
				   ,[RPTCURR1_CD]
				   ,[RPTCURR1]
				   ,[RPTCURR2_CD]
				   ,[RPTCURR2]
				   ,[EarnedPremRPTCURR1]
				   ,[EarnedAcquisitionCostRPTCURR1]
				   ,[EarnedCededPremRPTCURR1]
				   ,[EarnedCededAcquisitionCostRPTCURR1]
				   ,[EarnedPremRPTCURR2]
				   ,[EarnedAcquisitionCostRPTCURR2]
				   ,[EarnedCededPremRPTCURR2]
				   ,[EarnedCededAcquisitionCostRPTCURR2]
				   ,[Brokerage (Original)]
				   ,[AWAC RI Override (Original)]
				   ,[REINSDESIGNATIONCODE1]
				   ,[REINSDESIGNATIONCODE2]
				   ,[ORIGN_BRKR_CD]
				   ,[TransactionREVCD]
				   ,[direct_master_policy_be_id]
				   ,[ceded_master_policy_be_id])

        SELECT  ep_gp.[Policy Number] ,
                ep_gp.AccountingPeriod ,
                ep_gp.[Accounting Period Date] ,
                ep_gp.OriginalCurrencyCode ,
                ep_gp.TransactionBranchName ,
                ep_gp.TransactionBranchCode ,
                ep_gp.CededPolicyNumber ,
                PolicyStuff.CededPolicyName ,
                ep_gp.TransactionASLOB ,
                ep_gp.AssumedDirectFlag ,
                ep_gp.RiskLocationState ,
                ep_gp.RiskLocationStateCode ,
                ep_gp.RiskLocationCountry ,
                ep_gp.TransactionInsurerCode ,
                ep_gp.TransactionInsurerName ,
                ep_gp.[Earned Premium (USD)] ,
                ep_gp.[Earned Ceded Premium (USD)] ,
                ep_gp.[Earned Premium Plus Earned Ceded (USD)] ,
                ep_gp.[Earned Premium (Original)] ,
                ep_gp.[Earned Ceded Premium (Original)] ,
                ep_gp.[Premium (USD)] ,
                ep_gp.[Premium (Original)] ,
                ep_gp.[Ceded Premium (USD)] ,
                ep_gp.PremiumPlusCeded ,
                ep_gp.[Net Premium (USD)] ,
                ep_gp.[Ceded Net Premium (USD)] ,
                ep_gp.[Ceding Commission (USD)] ,
                ep_gp.[Brokerage (USD)] ,
                ep_gp.[Ceded Brokerage (USD)] ,
                ep_gp.[Commission (USD)] ,
                ep_gp.[Commission (Original)] ,
                ep_gp.[Ceded Commission (USD)] ,
                ep_gp.[Acquisition Cost (USD)] ,
                ep_gp.[Acquisition Cost (Original)] ,
                ep_gp.[Ceded Acquisition Cost (USD)] ,
                ep_gp.[AWAC RI Override (USD)] ,
                ep_gp.[Ceded AWAC RI Override (USD)] ,
                ep_gp.[Ceded Tax (USD)] ,
                ep_gp.[Ceded Premium Tax Deduction (USD)] ,
                ep_gp.[Earned Acquisition Cost (USD)] ,
                ep_gp.[Earned Ceded Acquisition Cost (USD)] ,
                ep_gp.[Earned Acquisition Cost (Original)] ,
                ep_gp.[Earned Ceded Acquisition Cost (Original)] ,
                ep_gp.[Ceded Premium (Original)] ,
                ep_gp.[Ceded Net Premium (Original)] ,
                ep_gp.[Ceded Acquisition Cost (Original)] ,
                ep_gp.[Ceding Commission (Original)] ,
                PolicyStuff.[Policy Type] ,
                PolicyStuff.[Inception Date] ,
                PolicyStuff.[Policy Status] ,
                PolicyStuff.[Expiry Date] ,
                PolicyStuff.[Product Group Name] ,
                EP_GP.TransactionProdDeptName ,
                EP_GP.TransactionProdDeptCode ,
                PolicyStuff.[Section Name] ,
                PolicyStuff.PUC ,
                PolicyStuff.[PUC Code] ,
                PolicyStuff.[Policy Coverage Type Code] ,
                PolicyStuff.[Policy Coverage Type] ,
                PolicyStuff.[Broker Code] ,
                PolicyStuff.[Broker Name] ,
                PolicyStuff.[Assured Name] ,
                PolicyStuff.[Assured DBNumber] ,
                PolicyStuff.[Assured Country] ,
                PolicyStuff.[Assured Region] ,
                PolicyStuff.[Assured State] ,
                PolicyStuff.[Underwriter Name] ,
                PolicyStuff.[Reassured Name] ,
                PolicyStuff.[Assured RPII Flag] ,
                PolicyStuff.[Broker RPII Flag] ,
                PolicyStuff.[Reassured RPII Flag] , 
                0 AS [RPII Accounting Gross Premium (USD)] ,
                0 AS [RPII 2004 Accounting Gross Premium (USD)] ,
                0 AS [RPII Accounting Gross Ceded Premium (USD)] ,
                0 AS [RPII 2004 Accounting Gross Ceded Premium (USD)] ,
                0 AS [RPII Accounting Net Premium (USD)] ,
                0 AS [RPII 2004 Accounting Net Premium (USD)] ,
                0 AS [RPII Accounting Earned Premium (USD)] ,
                0 AS [RPII 2004 Accounting Earned Premium (USD)] ,
                0 AS [RPII Accounting Earned Ceded Premium (USD)] ,
                0 AS [RPII 2004 Accounting Earned Ceded Premium (USD)] ,
                0 AS [RPII Accounting Net Earned Ceded Premium (USD)] ,
                0 AS [RPII 2004 Accounting Net Earned Ceded Premium (USD)] ,
                PolicyStuff.[Occurrence Limit (USD)] ,
                PolicyStuff.[Occurrence Part Of (USD)] ,
                PolicyStuff.[Occurrence Attachment (USD)] ,
                EP_GP.ParticipantCode ,
                EP_GP.ParticipantName ,
                EP_GP.PolicySectionDetailCode ,
                ep_gp.[Earned Premium (USD)] + ep_gp.[Earned Acquisition Cost (USD)] AS [Net Earned Premium (USD)] ,
                EP_GP.AdjAccountPeriod ,
                EP_GP.ICP ,
                EP_GP.RIPolicySectionDetailCode ,
                EP_GP.ICP_Flag ,
                PolicyStuff.US_BUSINESS_TYPE ,
                EP_GP.RIPolicySectionName ,
                EP_GP.TransactionICPFlag ,
                CAST(EP_GP.TransactionICP AS VARCHAR(20)) AS TransactionICP ,
                EP_GP.TransactionLOBCode ,
                EP_GP.TransactionLOBName ,
                PolicyStuff.BRKRGRP_NAME ,
                PolicyStuff.BRKRGRP_CD ,
                PolicyStuff.PolicySource ,
                EP_GP.TransactionBranchGroup ,
                CASE 
					WHEN EP_GP.L01 IN ('AOZ','ASC','AHC') AND PolicyStuff.PolicySource='GENIUS' AND ISNULL(policystuff.AwwFlag,'N')='N' THEN ISNULL(ALM.actuariallob,'Uncoded')  COLLATE DATABASE_DEFAULT
					ELSE PolicyStuff.ActuarialLOB COLLATE DATABASE_DEFAULT
				END AS ActuarialLob ,
                PolicyStuff.AssuredNAICCode ,
                PolicyStuff.PolicySubProduct ,
                EP_GP.solvency_II_regulatory_key ,
                PolicyStuff.EXP_DATE_GEN_WARRANTIES ,
                PolicyStuff.AwwFlag ,
                PolicyStuff.MasterAffiliateFlag ,
                PolicyStuff.MasterPolicyNumber ,
                PolicyStuff.AFFILIATE_BUSINESSTYPE , 
                PolicyStuff.AFFILIATE_BUSINESSTYPE_NAME , 
                PolicyStuff.AFFILIATE_BRANCH , 
                PolicyStuff.AFFILIATE_BRANCH_CD , 
                PolicyStuff.AFFILIATE_BRANCH_NAME , 
                PolicyStuff.AFFILIATE_DEPT , 
                PolicyStuff.AFFILIATE_DEPT_CD , 
                PolicyStuff.AFFILIATE_DEPT_NAME , 
                PolicyStuff.AFFILIATE_BRCH_GROUP , 
                PolicyStuff.Affiliate_Branch_Group_CD , 
                PolicyStuff.AFFILIATE_BRANCH_GROUP_NAME , 
                PolicyStuff.AFFILIATE_PLCY_LOB ,
                PolicyStuff.AFFILIATE_PLCY_LOB_CD , 
                PolicyStuff.AFFILIATE_PLCY_LOB_NAME , 
                PolicyStuff.AFFILIATE_GL_T1CODE ,
                PolicyStuff.CededPolicyType ,
                PolicyStuff.YOA ,
                EP_GP.SUBJECTPREMIUM ,
                EP_GP.SUBJECTPREMIUM_ORIG ,
                EP_GP.MBU ,
                EP_GP.L01 ,
                EP_GP.L02 ,
                EP_GP.L03 ,
                EP_GP.L04 ,
                EP_GP.L05 ,
                EP_GP.L06 ,
                EP_GP.L07 ,
                EP_GP.L08 ,
                EP_GP.L09 ,
                EP_GP.L10 ,
                EP_GP.GD1 ,
                EP_GP.GD8 ,
                EP_GP.RPTCURR1_CD ,
                EP_GP.RPTCURR1 ,
                EP_GP.RPTCURR2_CD ,
                EP_GP.RPTCURR2 ,
                EP_GP.EarnedPremRPTCURR1 ,
                EP_GP.EarnedAcquisitionCostRPTCURR1 ,
                EP_GP.EarnedCededPremRPTCURR1 ,
                EP_GP.EarnedCededAcquisitionCostRPTCURR1 ,
                EP_GP.EarnedPremRPTCURR2 ,
                EP_GP.EarnedAcquisitionCostRPTCURR2 ,
                EP_GP.EarnedCededPremRPTCURR2 ,
                EP_GP.EarnedCededAcquisitionCostRPTCURR2 ,
                EP_GP.BROKERAGE ,
                EP_GP.AWAC_RI_OVERRIDE ,
                ep_gp.REINSDESIGNATIONCODE1 ,
                ep_gp.REINSDESIGNATIONCODE2 ,
                ep_gp.ORIGN_BRKR_CD ,
                ep_gp.TransactionREVCD ,
                PolicyStuff.direct_master_policy_be_id,
				PolicyStuff.ceded_master_policy_be_id
                
        FROM    AW_EDW.legacy.genius_premiums ep_gp
                
                INNER JOIN AW_EDW.legacy.genius_policy_details PolicyStuff ON ep_gp.PolicySectionDetailCode = PolicyStuff.PolicySectionDetailCode
                                                              AND ep_gp.[Policy Number] = PolicyStuff.[Policy Number]
                                                              AND ep_gp.RIPolicySectionDetailCode = PolicyStuff.RIPolicySectionDetailCode
				OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.ActuarialLobMap ALM WHERE  ISNULL(NULLIF(ALM.L01,'%'),ISNULL(ep_gp.L01,'ZZZ')) = ISNULL(ep_gp.L01,'ZZZ') collate database_default
															and  isnull(NULLIF(ALM.L03,'%'),ISNULL(ep_gp.l03,'ZZZ')) = isnull(ep_gp.l03,'ZZZ') collate database_default
															and  isnull(NULLIF(ALM.l06,'%'),ISNULL(ep_gp.L06,'ZZZ')) = isnull(ep_gp.L06,'ZZZ') collate database_default
															and  isnull(NULLIF(ALM.TransactionBranchCode,'%'),ISNULL(ep_gp.TransactionBranchCode,'')) = isnull(ep_gp.TransactionBranchCode,'') collate database_default
															and  isnull(NULLIF(ALM.source_key,-1),2)    =2
							  ORDER BY ALM.ActuarialLobMapId DESC  ) ALM

                
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH

