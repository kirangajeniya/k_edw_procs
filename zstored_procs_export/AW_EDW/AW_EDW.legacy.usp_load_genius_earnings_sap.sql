-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_genius_earnings_sap


CREATE   PROCEDURE legacy.usp_load_genius_earnings_sap
AS 
BEGIN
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

		DROP TABLE IF EXISTS #Parameters

		SELECT ProcessingDate = SYSDATETIME()
		INTO #Parameters

		-- get the period(s) available for processing
		DROP TABLE IF EXISTS #ProcessPeriod

		SELECT DISTINCT ges.AccountingPeriod
			,AccountingPeriodDate = CAST(ges.AccountingDate AS DATE)
			,IncludeCeded = ges.IsCeded
			,IncludeGross = ges.IsGross
		INTO #ProcessPeriod
		FROM AW_STG.sap.GeniusEarningsStage ges

		DELETE ges
		FROM AW_EDW.legacy.genius_earnings_sap ges
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = ges.[Accounting Period Date]
			AND pp.IncludeCeded = ges.IsCeded
			AND pp.IncludeGross = ges.IsGross

		DROP TABLE IF EXISTS #ActuarialLobMap

		CREATE TABLE #ActuarialLobMap
		(L01 CHAR(3) NOT NULL
		,L03 VARCHAR(7) NOT NULL
		,L06 CHAR(4) NOT NULL
		,TransactionBranchCode VARCHAR(10) NOT NULL
		,actuariallob VARCHAR(100) NULL
		,PRIMARY KEY (L01, L03, L06, TransactionBranchCode)
		)

		INSERT INTO #ActuarialLobMap
			(L01
			,L03
			,L06
			,TransactionBranchCode
			,actuariallob
			)
		SELECT y.L01
			,y.L03
			,y.L06
			,y.TransactionBranchCode
			,y.actuariallob
		FROM (
			SELECT x.L01
				,x.L03
				,x.L06
				,x.TransactionBranchCode
				,alm.actuariallob
				,HighestPriority = ROW_NUMBER() OVER (PARTITION BY x.L01, x.L03, x.L06, x.TransactionBranchCode ORDER BY alm.ActuarialLobMapId DESC)
			FROM (
				SELECT DISTINCT L01 = COALESCE(gps.L01, 'ZZZ')
					,L03 = COALESCE(gps.L03, 'ZZZ')
					,L06 = COALESCE(gps.L06, 'ZZZ')
					,TransactionBranchCode = COALESCE(gps.TransactionBranchCode, '')
				FROM AW_EDW.legacy.genius_premiums_sap gps
				CROSS JOIN #Parameters prm
				INNER JOIN #ProcessPeriod pp
					ON pp.AccountingPeriodDate = gps.[Accounting Period Date]
					AND (pp.IncludeCeded = gps.IsCeded
						OR pp.IncludeGross = gps.IsGross)
				) x
			LEFT JOIN DM_DataStandard.dbo.ActuarialLobMap alm
				ON COALESCE(NULLIF(alm.L01,'%'), x.L01) = x.L01 COLLATE DATABASE_DEFAULT
				AND COALESCE(NULLIF(alm.L03,'%'), x.L03) = x.L03 COLLATE DATABASE_DEFAULT
				AND COALESCE(NULLIF(alm.L06,'%'), x.L06) = x.L06 COLLATE DATABASE_DEFAULT
				AND COALESCE(NULLIF(alm.TransactionBranchCode, '%'), x.TransactionBranchCode) = x.TransactionBranchCode COLLATE DATABASE_DEFAULT
				AND COALESCE(NULLIF(alm.source_key, -1), 2) = 2
			) y
		WHERE y.HighestPriority = 1

		INSERT INTO aw_edw.legacy.genius_earnings_sap
				   ([Policy Number]
				   ,AccountingPeriod
				   ,[Accounting Period Date]
				   ,OriginalCurrencyCode
				   ,Branch
				   ,TransactionBranchCode
				   ,CededPolicyNumber
				   ,CededPolicyName
				   ,TransactionASLOB
				   ,AssumedDirectFlag
				   ,RiskLocationState
				   ,RiskLocationStateCode
				   ,RiskLocationCountry
				   ,TransactionInsurerCode
				   ,TransactionInsurerName
				   ,[Earned Premium (USD)]
				   ,[Earned Ceded Premium (USD)]
				   ,[Earned Premium Plus Earned Ceded (USD)]
				   ,[Earned Premium (Original)]
				   ,[Earned Ceded Premium (Original)]
				   ,[Premium (USD)]
				   ,[Premium (Original)]
				   ,[Ceded Premium (USD)]
				   ,PremiumPlusCeded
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
				   ,PUC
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
				   ,PolicySectionDetailCode
				   ,[Net Earned Premium (USD)]
				   ,AdjAccountPeriod
				   ,ICP
				   ,RIPolicySectionDetailCode
				   ,ICP_Flag
				   ,USBusinessType
				   ,RIPolicySectionName
				   ,TransactionICPFlag
				   ,TransactionICP
				   ,LOB_CD
				   ,LOB_NAME
				   ,BRKRGRP_NAME
				   ,BRKRGRP_CD
				   ,PolicySource
				   ,BranchGroup
				   ,ActuarialLOB
				   ,AssuredNAICCode
				   ,PolicySubProduct
				   ,solvency_II_regulatory_key
				   ,EXP_DATE_GEN_WARRANTIES
				   ,AwwFlag
				   ,MasterAffiliateFlag
				   ,MasterPolicyNumber
				   ,AFFILIATE_BUSINESSTYPE
				   ,AFFILIATE_BUSINESSTYPE_NAME
				   ,AFFILIATE_BRANCH
				   ,AFFILIATE_BRANCH_CD
				   ,AFFILIATE_BRANCH_NAME
				   ,AFFILIATE_DEPT
				   ,AFFILIATE_DEPT_CD
				   ,AFFILIATE_DEPT_NAME
				   ,AFFILIATE_BRCH_GROUP
				   ,Affiliate_Branch_Group_CD
				   ,AFFILIATE_BRANCH_GROUP_NAME
				   ,AFFILIATE_PLCY_LOB
				   ,AFFILIATE_PLCY_LOB_CD
				   ,AFFILIATE_PLCY_LOB_NAME
				   ,AFFILIATE_GL_T1CODE
				   ,CededPolicyType
				   ,YOA
				   ,SUBJECTPREMIUM
				   ,SUBJECTPREMIUM_ORIG
				   ,MBU
				   ,L01
				   ,L02
				   ,L03
				   ,L04
				   ,L05
				   ,L06
				   ,L07
				   ,L08
				   ,L09
				   ,L10
				   ,GD1
				   ,GD8
				   ,RPTCURR1_CD
				   ,RPTCURR1
				   ,RPTCURR2_CD
				   ,RPTCURR2
				   ,EarnedPremRPTCURR1
				   ,EarnedAcquisitionCostRPTCURR1
				   ,EarnedCededPremRPTCURR1
				   ,EarnedCededAcquisitionCostRPTCURR1
				   ,EarnedPremRPTCURR2
				   ,EarnedAcquisitionCostRPTCURR2
				   ,EarnedCededPremRPTCURR2
				   ,EarnedCededAcquisitionCostRPTCURR2
				   ,[Brokerage (Original)]
				   ,[AWAC RI Override (Original)]
				   ,REINSDESIGNATIONCODE1
				   ,REINSDESIGNATIONCODE2
				   ,ORIGN_BRKR_CD
				   ,TransactionREVCD
				   ,direct_master_policy_be_id
				   ,ceded_master_policy_be_id
				   ,CreatedDate
				   ,IsCeded
				   ,IsGross
				   )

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
				,CreatedDate = prm.ProcessingDate
				,ep_gp.IsCeded
				,ep_gp.IsGross
                
        FROM    AW_EDW.legacy.genius_premiums_sap ep_gp
		CROSS JOIN #Parameters prm
		INNER JOIN #ProcessPeriod pp
			ON pp.AccountingPeriodDate = ep_gp.[Accounting Period Date]
			AND pp.IncludeCeded = ep_gp.IsCeded
			AND pp.IncludeGross = ep_gp.IsGross
                
                INNER JOIN AW_EDW.legacy.genius_policy_details PolicyStuff ON ep_gp.PolicySectionDetailCode = PolicyStuff.PolicySectionDetailCode
                                                              AND ep_gp.[Policy Number] = PolicyStuff.[Policy Number]
                                                              AND ep_gp.RIPolicySectionDetailCode = PolicyStuff.RIPolicySectionDetailCode
		INNER JOIN #ActuarialLobMap alm
			ON alm.L01 = COALESCE(ep_gp.L01, 'ZZZ')
			AND alm.L03 = COALESCE(ep_gp.L03, 'ZZZ')
			AND alm.L06 = COALESCE(ep_gp.L06, 'ZZZ')
			AND alm.TransactionBranchCode = COALESCE(ep_gp.TransactionBranchCode, 'ZZZ')

                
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
END
