-- Database: Accounting
-- Schema: AT
-- Procedure: load_tbl_ep_gp


CREATE   PROCEDURE at.load_tbl_ep_gp
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = 'dbo.tbl_ep_gp_v6'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		 

			/* Clear earning table */
			TRUNCATE TABLE Accounting.at.tbl_ep_gp
		    ALTER Index IX_tbl_ep_gp_AdjAccountPeriod ON Accounting.at.tbl_ep_gp Disable;
		    ALTER Index IX_tbl_ep_gp_SourceUSBAssumedDirectFlag ON Accounting.at.tbl_ep_gp Disable;

	INSERT INTO  [Accounting].[at].[tbl_ep_gp]
           ([AdjAccountPeriod]
           ,[PolicySource]
           ,[Inception Date]
           ,[TransactionInsurerCode]
          -- ,[FinProdGroup]
           ,[RiskLocationState]
           ,[USBusinessType]
           --,[Product Department Code]
          -- ,[LOB_CD]
           ,[TransactionBranchCode]
           ,[AssumedDirectFlag]
           ,[TransactionASLOB]
           ,[OriginalCurrencyCode]
           ,[Premium (USD)]
           ,[Premium (Original)]
           ,[Ceded Premium (USD)]
		   ,[Ceded Premium (Original)]
           ,[Commission (USD)]
           ,[Commission (Original)]
           ,[Ceding Commission (USD)]
           ,[Acquisition Cost (USD)]
           ,[Acquisition Cost (Original)]
           ,[Ceded Acquisition Cost (USD)]
           ,[Ceded Acquisition Cost (Original)]
           ,[Earned Premium (USD)]
           ,[Earned Premium (Original)]
		   ,[Earned Acquisition Cost (USD)]
           ,[Earned Acquisition Cost (Original)]
           ,[Earned Ceded Premium (USD)]
           ,[Earned Ceded Premium (Original)]
           ,[Earned Ceded Acquisition Cost (USD)]
           ,[Earned Ceded Acquisition Cost (Original)]
		   ,MiscFeeUSD
		   ,MiscFeeOrig
         --  ,GEN_INT_T8
         --  ,GEN_INT_T1
         --  ,GEN_INT_T9
        --   ,USE_ANAL_T1
           ,AWWFLAG
           ,RiskLocationCountry
           ,RiskLocationStateCode
           ,ICPPercentage
			,MBU 
			,L_01 
			,L_02 
			,L_03 
			,L_04 
			,L_05 
			,L_06 
			,L_07 
			,L_08 
			,L_09 
			,L_10 
			,GD1 
			,RPTCURR1_CD 
			,RPTCURR1 
			,RPTCURR2_CD 
			,RPTCURR2 
			,[EarnedPremRPTCURR1]
			,[EarnedAcquisitionCostRPTCURR1]
			,[EarnedCededPremRPTCURR1]
			,[EarnedCededAcquisitionCostRPTCURR1]
			,[EarnedSubjectPremRPTCURR1]
			,EarnedMiscFeeRPTCURR1
			,[EarnedPremRPTCURR2]
			,[EarnedAcquisitionCostRPTCURR2]
			,[EarnedCededPremRPTCURR2]
			,[EarnedCededAcquisitionCostRPTCURR2]
			,[EarnedSubjectPremRPTCURR2]
			,EarnedMiscFeeRPTCURR2
            ,[Policy_Number]
			,YOA
			,TransactionREVCD
			,GD8
			,[EarnedMiscFee(USD)]
			,[EarnedMiscFee(Original)]
			,[is_procede]
			,[GD7]
			)	
			SELECT 
                           AccountingPeriod,
                           PolicySource,
                           [Inception Date],
                           TransactionInsurerCode,
                           --FinProdGroup,
                           RiskLocationState,
                           CONVERT(VARCHAR(25),'') as USBusinessType, 
                           --RTRIM([Product Department Code]) [Product Department Code],
                          -- LOB_CD,
                           Case
                                  When isNULL(AwwFlag,'N') = 'Y' And MasterAffiliateFlag IN('A','S')  Then AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
                                  Else TransactionBranchCode
                           End TransactionBranchCode,
                           CONVERT(VARCHAR(20),'') as AssumedDirectFlag,
                           TransactionASLOB,
                           OriginalCurrencyCode,
                           SUM([Premium (USD)]) AS [Premium (USD)],
                           SUM([Premium (Original)]) AS [Premium (Original)],
                           SUM([Ceded Premium (USD)]) AS [Ceded Premium (USD)],
                           SUM([Ceded Premium (Original)]) AS [Ceded Premium (Original)],
                           SUM([Commission (USD)]) AS [Commission (USD)],
                           SUM([Commission (Original)]) AS [Commission (Original)],
                           SUM([Ceding Commission (USD)]) AS [Ceding Commission (USD)],
                           SUM([Acquisition Cost (USD)]) AS [Acquisition Cost (USD)],
                           SUM([Acquisition Cost (Original)]) AS [Acquisition Cost (Original)],
                           SUM([Ceded Acquisition Cost (USD)]) AS [Ceded Acquisition Cost (USD)],
                           SUM([Ceded Acquisition Cost (Original)]) AS [Ceded Acquisition Cost (Original)],
                           SUM([Earned Premium (USD)]) AS [Earned Premium (USD)],
                           SUM([Earned Premium (Original)]) AS [Earned Premium (Original)],
                           SUM([Earned Acquisition Cost (USD)]) * -1 AS [Earned Acquisition Cost (USD)], -- Sign flipped using -1
                           SUM([Earned Acquisition Cost (Original)]) * -1 AS [Earned Acquisition Cost (Original)],
                           SUM([Earned Ceded Premium (USD)]) AS [Earned Ceded Premium (USD)],
                           SUM([Earned Ceded Premium (Original)]) AS [Earned Ceded Premium (Original)],
                           SUM([Earned Ceded Acquisition Cost (USD)]) AS [Earned Ceded Acquisition Cost (USD)],
                           SUM([Earned Ceded Acquisition Cost (Original)]) AS [Earned Ceded Acquisition Cost (Original)]
                           ,SUM(MiscFeeUSD) AS MiscFeeUSD
                           ,SUM(MiscFeeOrig) AS MiscFeeOrig
                           --,Convert(Varchar(10), '') as GEN_INT_T8
                           --,Convert(Varchar(4),'') GEN_INT_T1
                           --,Convert(Varchar(1),'') GEN_INT_T9
                          -- ,Convert(Varchar(15),'') USE_ANAL_T1
						   
						   /*Case
                                  When isNULL(AwwFlag,'N') = 'Y' Then
                                         --AWW Policy
                                         Case 
                                                When MasterAffiliateFlag = 'M' Then
                                                       BTM.BusinessTypeCode + 'M'
                                                When MasterAffiliateFlag IN('A','S') Then
                                                       --Need to know the Branch of Master Policy
                                                       AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
                                         End
                                  Else
                                         --Not AWW Policy
                                         --Do the Regular thing for T1
                                         BTM.BusinessTypeCode
                           End 
                           as USE_ANAL_T1*/
                           ,isNULL(AwwFlag,'N') AwwFlag
                           ,RiskLocationCountry 
                           ,RiskLocationStateCode
                           ,case when  ISNUMERIC(TransactionICP) = 1 then 
                                           CASE When cast(TransactionICP as decimal(20,2))= 0 Then NULL 
                                                   Else cast(TransactionICP as decimal(20,2)) 
                                           END
                                 else NULL end as ICPPercentage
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
                           ,RPTCURR1_CD
                           ,RPTCURR1
                           ,RPTCURR2_CD
                           ,RPTCURR2
                           ,SUM([Earned Premium (RPTCURR1)]) AS [EarnedPremRPTCURR1]
                           ,SUM([earned Acquisition Cost (RPTCURR1)]) * -1 AS [EarnedAcquisitionCostRPTCURR1] -- Sign flipped using -1 to be consistent with old code
                           ,SUM([Earned Ceded Premium (RPTCURR1)]) AS  [EarnedCededPremRPTCURR1]
                           ,SUM([Earned Ceded Acquisition Cost (RPTCURR1)]) AS [EarnedCededAcquisitionCostRPTCURR1]
                           ,SUM([Earned Subject Premium (RPTCURR1)]) AS [EarnedSubjectPremRPTCURR1]
                           ,SUM([Earned Misc Fee (RPTCURR1)]) AS [Earned Misc Fee (RPTCURR1)]
                           ,SUM([Earned Premium (RPTCURR2)]) AS [EarnedPremRPTCURR2]
                           ,SUM([earned Acquisition Cost (RPTCURR2)]) * -1 AS [EarnedAcquisitionCostRPTCURR2] -- Sign flipped using -1 to be consistent with old code
                           ,SUM([Earned Ceded Premium (RPTCURR2)]) AS [EarnedCededPremRPTCURR2]
                           ,SUM([Earned Ceded Acquisition Cost (RPTCURR2)] )AS [EarnedCededAcquisitionCostRPTCURR2]
                           ,SUM([Earned Subject Premium (RPTCURR2)]) AS [EarnedSubjectPremRPTCURR2]
                           ,SUM([Earned Misc Fee (RPTCURR2)]) AS [Earned Misc Fee (RPTCURR2)]
                           ,[Policy Number]
                           ,YOA
                           ,TransactionREVCD
                           ,GD8
                           ,SUM([Earned Misc Fee (USD)]) AS [Earned Misc Fee (USD)]
                           ,SUM([Earned Misc Fee (Original)]) AS [Earned Misc Fee (Original)]
						   ,CASE WHEN PolicySource = 'PREMIUM' THEN IIF(CededPolicyNumber = 'Uncoded' OR (CededPolicyNumber != 'Uncoded' AND CededPolicyName IS NULL),0,1) 
								ELSE NULL END AS is_procede
						   ,CASE WHEN PolicySource = 'PREMIUM' AND MBU = 'AHC' THEN RIGHT(PolicySectionDetailCode,3) ELSE NULL END AS GD7
                     FROM 
                           Earnings.dbo.tbl_ep_gp where ISNULL(LOB_CD,'Uncoded')<>'MMI_ARCH_HK'
                     GROUP BY
                           AccountingPeriod,
                           PolicySource,
                           [Policy Number],
                           [Inception Date],
                           TransactionInsurerCode,
                           RiskLocationState,
                           RiskLocationCountry,
                           RiskLocationStateCode,
                           Case
                                  When isNULL(AwwFlag,'N') = 'Y' And MasterAffiliateFlag IN('A','S')  Then AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
                                  Else TransactionBranchCode End,
                           TransactionASLOB,
                           OriginalCurrencyCode,
                           isNULL(AwwFlag,'N'),
                           case when  ISNUMERIC(TransactionICP) = 1 then 
                                           CASE When cast(TransactionICP as decimal(20,2))= 0 Then NULL 
                                                   Else cast(TransactionICP as decimal(20,2)) 
                                           END
                                 else NULL end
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
                           ,YOA
                           ,TransactionREVCD
						   ,CASE WHEN PolicySource = 'PREMIUM' THEN IIF(CededPolicyNumber = 'Uncoded' OR (CededPolicyNumber != 'Uncoded' AND CededPolicyName IS NULL),0,1) 
								ELSE NULL END
						   ,CASE WHEN PolicySource = 'PREMIUM' AND MBU = 'AHC' THEN RIGHT(PolicySectionDetailCode,3) ELSE NULL END
				/* Rebuild the non-clustered index on Accounting Period & MBU for performance */

			
			ALTER INDEX [IX_tbl_ep_gp_AdjAccountPeriod] ON [AT].[tbl_ep_gp] 
			REBUILD PARTITION = ALL WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
			
			ALTER INDEX [IX_tbl_ep_gp_SourceUSBAssumedDirectFlag] ON [AT].[tbl_ep_gp] 
			REBUILD PARTITION = ALL WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON)
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
                     
					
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

