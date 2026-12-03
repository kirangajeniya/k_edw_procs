-- Database: Accounting
-- Schema: dbo
-- Procedure: load_tbl_ep_gp_v6


 
CREATE  PROCEDURE  [dbo].[load_tbl_ep_gp_v6]
AS /*
 *	Name:			dbo.load_tbl_ep_gp
 *	Author:			Jeff Devine
 *	Date:			2011-06-07
 *	Description:	Loads local summary version of Earnings..tbl_ep_gp
 *	Revision:		2011-06-07 Jeff Devine - Original Version
 *					2011-08-06 Vikram Bade - The sign for [Earned Acquisition Cost (USD)] has been flipped with -1
 *					2012-06-02 Vikram Bade - Used RTRIM on Product Department Code
 *					2012-07-10 Vikram Bade - added [Ceded Acquisition Cost (Original)] and [Earned Ceded Acquisition Cost (Original)]
 *					2012-09-10 Vikram Bade - added Genius Query and also added 3 new columns to support Genius INT LLOYDS
 *					2012-09-26 Vikram Bade - Commented Genius Block until Genius Go Live but added few columns for support of Multi Currency.
 *					2013-05-02 Vikram Bade - Added new column USE_ANAL_T1 and AWWFLAG to handle the T1 coding for AWW Project
 *					2013-05-22 Vikram Bade - Updated T7 Logic
 *					2013-06-19 Vikram Bade - Updated the T8 for Lloyds International to add the logic for LSS
 *					2013-09-01 Vikram Bade - Added AWW Columns
 *                  2013-11-20 David Zhou  - Added RiskLocationCountry columns
 *                  2014-04-04 Vikram Bade - Updated the T1 Logic to use the Business Tyep Code from Earnings table if its NOT a AWW Policy
 *                  2014-05-12 David Zhou  - Changed the Select to Pick Accounting Period rather than ADJ Accounting Period
 *                  2015-07-17 Syeda Farzana - Added Standalone Policy (S) for ANAL_T1 code 
 *                  2015-11-20 Yogesh Shelar - Added following Reporting Currency Columns for SUN_V6 AT reporting requirement -  [EarnedPremRPTCURR1],[EarnedAcquisitionCostRPTCURR1],
 *											   [EarnedCededPremRPTCURR1][EarnedCededAcquisitionCostRPTCURR1],[EarnedSubjectPremRPTCURR1],[EarnedPremRPTCURR2],
 *											   [EarnedAcquisitionCostRPTCURR2],[EarnedCededPremRPTCURR2],[EarnedCededAcquisitionCostRPTCURR2],[EarnedSubjectPremRPTCURR2]
  *                  2015-11-30 Syeda Farzana - Added Policy Number 
 */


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
			
			/* Check to see if the clustered index exists, drop if so */
			IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_tbl_ep_gp_AdjAccountPeriod')
				BEGIN
					DROP INDEX IX_tbl_ep_gp_AdjAccountPeriod_v6 ON Accounting..tbl_ep_gp_v6
				END
			
			/* Clear earning table */
			TRUNCATE TABLE Accounting.dbo.tbl_ep_gp_v6
			
			/* Load summary table of all data needed for accounting treatments */
			--INSERT INTO Accounting.dbo.tbl_ep_gp_v6
			INSERT INTO [Accounting].[dbo].[tbl_ep_gp_v6]
           ([AdjAccountPeriod]
           ,[PolicySource]
           ,[Inception Date]
           ,[TransactionInsurerCode]
           ,[FinProdGroup]
           ,[RiskLocationState]
           ,[USBusinessType]
           ,[Product Department Code]
           ,[LOB_CD]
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
           ,GEN_INT_T8
           ,GEN_INT_T1
           ,GEN_INT_T9
           ,USE_ANAL_T1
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
			,[EarnedPremRPTCURR2]
			,[EarnedAcquisitionCostRPTCURR2]
			,[EarnedCededPremRPTCURR2]
			,[EarnedCededAcquisitionCostRPTCURR2]
			,[EarnedSubjectPremRPTCURR2]
            ,[Policy_Number]
			,YOA
			,TransactionREVCD
			)	
			SELECT
				--AdjAccountPeriod,
				AccountingPeriod,
				PolicySource,
				[Inception Date],
				TransactionInsurerCode,
				FinProdGroup,
				RiskLocationState,
				USBusinessType, 
				RTRIM([Product Department Code]) [Product Department Code],
				LOB_CD,
				Case
					When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag IN('A','S')  Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
					Else TransactionBranchCode
				End TransactionBranchCode, 
				AssumedDirectFlag,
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
				,Convert(Varchar(10), '') as GEN_INT_T8
				,Convert(Varchar(4),'') GEN_INT_T1
				,Convert(Varchar(1),'') GEN_INT_T9
				,Case
					When isNULL(AP.AwwFlag,'N') = 'Y' Then
						--AWW Policy
						Case 
							When AP.MasterAffiliateFlag = 'M' Then
								BTM.BusinessTypeCode + 'M'
							When AP.MasterAffiliateFlag IN('A','S') Then
								--Need to know the Branch of Master Policy
								APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
						End
					Else
						--Not AWW Policy
						--Do the Regular thing for T1
						BTM_E.BusinessTypeCode
				End 
				as USE_ANAL_T1
				,isNULL(AP.AwwFlag,'N') AwwFlag
				,dwe.RiskLocationCountry 
				,dwe.RiskLocationStateCode
				,case when  ISNUMERIC(dwe.TransactionICP) = 1 then 
						  CASE When cast(dwe.TransactionICP as decimal(20,2))= 0 Then NULL 
							   Else cast(dwe.TransactionICP as decimal(20,2)) 
						  END
				      else NULL 
					  end as ICPPercentage
				--,case when  ISNUMERIC(dwe.TransactionICP) = 1 then cast( dwe.TransactionICP as decimal(20,2))
				--else null end as ICPPercentage
				,dwe.MBU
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
				,SUM([EarnedPremRPTCURR1]) AS [EarnedPremRPTCURR1]
				,SUM([EarnedAcquisitionCostRPTCURR1]) * -1 AS [EarnedAcquisitionCostRPTCURR1] -- Sign flipped using -1 to be consistent with old code
				,SUM([EarnedCededPremRPTCURR1]) AS  [EarnedCededPremRPTCURR1]
				,SUM([EarnedCededAcquisitionCostRPTCURR1]) AS [EarnedCededAcquisitionCostRPTCURR1]
				,SUM([EarnedSubjectPremRPTCURR1]) AS [EarnedSubjectPremRPTCURR1]
				,SUM([EarnedPremRPTCURR2]) AS [EarnedPremRPTCURR2]
				,SUM([EarnedAcquisitionCostRPTCURR2]) * -1 AS [EarnedAcquisitionCostRPTCURR2] -- Sign flipped using -1 to be consistent with old code
				,SUM([EarnedCededPremRPTCURR2]) AS [EarnedCededPremRPTCURR2]
				,SUM([EarnedCededAcquisitionCostRPTCURR2]) AS [EarnedCededAcquisitionCostRPTCURR2]
				,SUM([EarnedSubjectPremRPTCURR2]) AS [EarnedSubjectPremRPTCURR2]
				,[Policy Number]
				,YOA
				,TransactionREVCD
			FROM 
				AW_EDW.legacy.darwin_earnings dwe
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW AP
						on AP.PLCY_NBR = dwe.[Policy Number] Collate Database_Default
					Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
						on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
					Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
						on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI
					Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM_E
						on BTM_E.EdwBusinessTypeCode = dwe.USBusinessType Collate Latin1_General_CI_AI							
			GROUP BY
				--AdjAccountPeriod,
				AccountingPeriod,
				PolicySource,
				[Inception Date],
				TransactionInsurerCode,
				FinProdGroup,
				RiskLocationState,
				USBusinessType, 
				[Product Department Code],
				TransactionBranchCode, 
				AssumedDirectFlag,
				TransactionASLOB,
				LOB_CD,
				OriginalCurrencyCode,
				isNULL(AP.AwwFlag,'N'),
				AP.MasterAffiliateFlag,
				APAE.AFFILIATE_GL_T1CODE,
				BTM.BusinessTypeCode,
				APAE.AFFILIATE_BRANCH_CD,
				dwe.RiskLocationCountry,
				dwe.RiskLocationStateCode,
				case when  ISNUMERIC(dwe.TransactionICP) = 1 then 
						  CASE When cast(dwe.TransactionICP as decimal(20,2))= 0 Then NULL 
							   Else cast(dwe.TransactionICP as decimal(20,2)) 
						  END
				      else NULL 
			    end,
				BTM_E.BusinessTypeCode
				,dwe.MBU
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
				,[Policy Number]
				,YOA
				,TransactionREVCD
			UNION ALL
			SELECT
				--AdjAccountPeriod,
				AccountingPeriod,
				PolicySource,
				[Inception Date],
				TransactionInsurerCode,
				NULL AS FinProdGroup,
				RiskLocationState,
				USBusinessType, 
				RTRIM([Product Department Code]) [Product Department Code],
				LOB_CD,
				Case
					When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag IN('A','S')  Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
					Else TransactionBranchCode
				End TransactionBranchCode, 
				AssumedDirectFlag,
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
				,Convert(Varchar(10),CASE
					WHEN SIF_OIF = 'SIF' And legal.SunGLLegalEntityCode = 'ASP' THEN 'SGTF'
					WHEN SIF_OIF = 'OIF' And legal.SunGLLegalEntityCode = 'ASP' THEN 'OFGTF'
					WHEN SIF_OIF = 'SIF' And legal.SunGLLegalEntityCode = 'ALB' THEN 'MYTF'
					WHEN SIF_OIF = 'OIF' And legal.SunGLLegalEntityCode = 'ALB' THEN 'OFGTF'
					WHEN SIF_OIF = 'SIF' And legal.SunGLLegalEntityCode = 'LSS' THEN 'SGTF'
					WHEN SIF_OIF = 'OIF' And legal.SunGLLegalEntityCode = 'LSS' THEN 'OFGTF'					
					ELSE ''
				END) as GEN_INT_T8
				,Convert(Varchar(4),YEAR([Inception Date])) GEN_INT_T1,UPPER(SubString(ep.[Product Group Name],1,1)) GEN_INT_T9
				,Case
					When isNULL(AP.AwwFlag,'N') = 'Y' Then
						--AWW Policy
						Case 
							When AP.MasterAffiliateFlag = 'M' Then
								BTM.BusinessTypeCode + 'M'
							When AP.MasterAffiliateFlag IN('A','S') Then
								--Need to know the Branch of Master Policy
								APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
						End
					Else
						--Not AWW Policy
						--Do the Regular thing for T1
						BTM_E.BusinessTypeCode
				End 
				as USE_ANAL_T1
				,isNULL(AP.AwwFlag,'N') AwwFlag,
				Null as RiskLocationCountry
				,RiskLocationStateCode
				,case when  ISNUMERIC(ep.TransactionICP) = 1 then 
						  CASE When cast(ep.TransactionICP as decimal(20,2))= 0 Then NULL 
							   Else cast(ep.TransactionICP as decimal(20,2)) 
						  END
				      else NULL 
					  end as ICPPercentage
				--,case when  ISNUMERIC(ep.ICP) = 1 then cast( ep.ICP as decimal(20,2))
				--else null end as ICPPercentage
				,ep.MBU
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
				,SUM([EarnedPremRPTCURR1]) AS [EarnedPremRPTCURR1]
				,SUM([EarnedAcquisitionCostRPTCURR1]) * -1 AS [EarnedAcquisitionCostRPTCURR1]  -- Sign flipped using -1 to be consistent with old code
				,SUM([EarnedCededPremRPTCURR1]) AS  [EarnedCededPremRPTCURR1]
				,SUM([EarnedCededAcquisitionCostRPTCURR1]) AS [EarnedCededAcquisitionCostRPTCURR1]
				,null AS [EarnedSubjectPremRPTCURR1]
				,SUM([EarnedPremRPTCURR2]) AS [EarnedPremRPTCURR2]
				,SUM([EarnedAcquisitionCostRPTCURR2]) * -1 AS [EarnedAcquisitionCostRPTCURR2]  -- Sign flipped using -1 to be consistent with old code
				,SUM([EarnedCededPremRPTCURR2]) AS [EarnedCededPremRPTCURR2]
				,SUM([EarnedCededAcquisitionCostRPTCURR2]) AS [EarnedCededAcquisitionCostRPTCURR2]
				,null AS [EarnedSubjectPremRPTCURR2]
				,[Policy Number]
				,YOA
				,TransactionREVCD
			FROM 
				AW_EDW.legacy.genius_earnings ep
				INNER JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] AP on ep.[Policy Number] = AP.[PLCY_NBR] collate database_default
				Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
						on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
				Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
						on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI
				Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal
						on legal.LegalEntityCode = ep.TransactionInsurerCode Collate Latin1_General_CI_AI
						And legal.BranchCode = 
						Case
							When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag IN('A','S')  Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
							Else TransactionBranchCode
						End
						Collate Latin1_General_CI_AI
				Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM_E
						on BTM_E.EdwBusinessTypeCode = ep.USBusinessType Collate Latin1_General_CI_AI	
			GROUP BY
				--AdjAccountPeriod,
				AccountingPeriod,
				PolicySource,
				[Inception Date],
				TransactionInsurerCode,
				--FinProdGroup,
				RiskLocationState,
				USBusinessType, 
				[Product Department Code],
				TransactionBranchCode, 
				AssumedDirectFlag,
				TransactionASLOB,
				OriginalCurrencyCode,
				SIF_OIF,
				ep.LOB_CD,
				ep.[Product Group Name],
				isNULL(AP.AwwFlag,'N'),
				AP.MasterAffiliateFlag,
				APAE.AFFILIATE_GL_T1CODE,
				BTM.BusinessTypeCode,
				APAE.AFFILIATE_BRANCH_CD,
				legal.SunGLLegalEntityCode,
				RiskLocationStateCode
				,case when  ISNUMERIC(ep.TransactionICP) = 1 then 
						  CASE When cast(ep.TransactionICP as decimal(20,2))= 0 Then NULL 
							   Else cast(ep.TransactionICP as decimal(20,2)) 
						  END
				      else NULL 
					  end,
				BTM_E.BusinessTypeCode
				,ep.MBU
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
				,[Policy Number]
				,YOA
				,TransactionREVCD
				
			/* Add clustered index on period for performance */
			CREATE CLUSTERED INDEX IX_tbl_ep_gp_AdjAccountPeriod_v6 ON dbo.tbl_ep_gp_v6 (
				AdjAccountPeriod ASC
			)WITH 
				(PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = OFF, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) 		
						
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
            /*Update etl_controller:*/
                       
        /*EXEC etl.dbo.update_etl_controller @p_process_name = @v_process_name,
            @p_rows_processed = @v_rows_processed,
            @p_data_datetime = @v_data_datetime,
            @p_process_start_datetime = @v_process_start_datetime,
            @p_process_end_datetime = @v_process_end_datetime,
            @p_error_number = @v_error, @p_comment = NULL,
            @p_max_processed_event_id = @v_max_event_id							 */
						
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

/*        EXEC etl.dbo.update_etl_controller @p_process_name = @v_process_name,
            @p_rows_processed = @v_rows_processed,
            @p_process_start_datetime = @v_process_start_datetime,
            @p_data_datetime = @v_data_datetime,
            @p_process_end_datetime = @v_process_end_datetime,
            @p_error_number = @v_error, @p_comment = @v_user_message,
            @p_max_processed_event_id = @v_max_event_id */

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			SELECT * FROM etl.dbo.error_log
    END CATCH	


