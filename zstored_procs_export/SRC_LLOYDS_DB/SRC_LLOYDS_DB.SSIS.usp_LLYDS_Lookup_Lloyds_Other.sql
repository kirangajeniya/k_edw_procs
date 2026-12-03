-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Lookup_Lloyds_Other


CREATE PROCEDURE SSIS.usp_LLYDS_Lookup_Lloyds_Other
AS 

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

    BEGIN TRY 

        BEGIN TRANSACTION 
		
		DECLARE @vdtCurrentDate AS DATETIME

		SET @vdtCurrentDate = GETDATE()

		/*** CODE START ***/

		/*****************************************
		 Added by rmotiani 09/10/2010
		 Table required for Lloyds Signings report
 
		 *****************************************/

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS

		INSERT INTO    EDW_PREPROD.dbo.LOOKUP_LLOYDS_SIGNINGS
		SELECT  *
		FROM    SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_Signings

		/*****************************************
		 Added by rmotiani 09/10/2010
		 Table required for Lloyds Policy Debt View
 
		*****************************************/

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT

		INSERT INTO    EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT
		SELECT  *
		FROM    SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_PolicyDebt
 

		INSERT INTO EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
				   (LPolicyLiabilityCustomInstalmentKEY
				   ,lOriginalPolicySectionKey
				   ,lPolicyLiabilityKey
				   ,lLiabilityPremiumCcyKey
				   ,SectionReference
				   ,PremiumCCY
				   ,PremiumType
				   ,PremiumTypeDesc
				   ,PremiumBasis
				   ,PremiumBasisDesc
				   ,d100PCPremiumOC
				   ,DeductionsTotal
				   ,PremiumInstalment
				   ,InstalmentPC
				   ,InstalmentInceptionDate
				   ,TermsOfTrade
				   ,DueDate
				   ,OriginalPremiumRateOfExchange
				   ,WrittenLinePC
				   ,EstimatedLinePC
				   ,SignedLinePC
				   ,OrderPC
				   ,Gross_PremiumOCOurShareSigned
				   ,DeductionsOCOurShareSigned
				   ,Net_PremiumOCOurShareSigned
				   ,GrossPremiumUSDOurShare_Signed
				   ,DeductionsUSDOurShareSigned
				   ,NetPremiumUSDOurShareSigned
				   ,SectionStatus
				   ,GrossAllocatedCashOriginal
				   ,GrossAllocatedCashUSD
				   ,NetAllocatedCashOriginal
				   ,NetAllocatedCashUSD
				   ,GrossOutstandingDebtOriginal
				   ,GrossOutstandingDebtUSD
				   ,NetOutstandingDebtOriginal
				   ,NetOutstandingDebtUSD
				   ,GrossUnallocatedCashOriginal
				   ,GrossUnallocatedCashUSD
				   ,NetUnallocatedCashOriginal
				   ,NetUnallocatedCashUSD
				   ,AllocationSeq
				   --,CashExchangeRateUSD
				   ,GrossCashOriginal
				   ,GrossCashUSD
				   ,NetCashOriginal
				   ,NetCashUSD
				   ,GrossPremiumOCOurShareSignedCummOriginal
				   ,GrossPremiumOCOurShareSignedCummUSD
				   ,NetPremiumOCOurShareSignedCummOriginal
				   ,NetPremiumOCOurShareSignedCummUSD
				   ,GrossPremiumOCOurShareSignedCummOriginalDiff
				   ,GrossPremiumOCOurShareSignedCummUSDDiff
				   ,NetPremiumOCOurShareSignedCummOriginalDiff
				   ,NetPremiumOCOurShareSignedCummUSDDiff
        
				   )
				   SELECT
				   LPolicyLiabilityCustomInstalmentKEY
				   ,lOriginalPolicySectionKey
				   ,lPolicyLiabilityKey
				   ,lLiabilityPremiumCcyKey
				   ,SectionReference
				   ,PremiumCCY
				   ,PremiumType
				   ,PremiumTypeDesc
				   ,PremiumBasis
				   ,PremiumBasisDesc
				   ,d100PCPremiumOC
				   ,DeductionsTotal
				   ,PremiumInstalment
				   ,InstalmentPC
				   ,InstalmentInceptionDate
				   ,TermsOfTrade
				   ,DueDate
				   ,OriginalPremiumRateOfExchange
				   ,WrittenLinePC
				   ,EstimatedLinePC
				   ,SignedLinePC
				   ,OrderPC
				   ,GrossPremiumOCOurShareReporting---instead of signed measures use reporting
				   ,DeductionsOCOurShareReporting
				   ,NetPremiumOCOurShareReporting
				   ,GrossPremiumUSDOurShareReporting
				   ,DeductionsUSDOurShareReporting
				   ,NetPremiumUSDOurShareReporting
				   ,SectionStatus
				   ,GrossAllocatedCashOriginal
				   ,GrossAllocatedCashUSD
				   ,NetAllocatedCashOriginal
				   ,NetAllocatedCashUSD
				   ,GrossOutstandingDebtOriginal
				   ,GrossOutstandingDebtUSD
				   ,NetOutstandingDebtOriginal
				   ,NetOutstandingDebtUSD
				   ,GrossUnallocatedCashOriginal
				   ,GrossUnallocatedCashUSD
				   ,NetUnallocatedCashOriginal
				   ,NetUnallocatedCashUSD
				   ,AllocationSeq
				   --,CashExchangeRateUSD
				   ,0 AS GrossCashOriginal
				   ,0 AS GrossCashUSD
				   ,0 AS NetCashOriginal
				   ,0 AS NetCashUSD
				   ,0 AS GrossPremiumOCOurShareSignedCummOriginal
				   ,0 AS GrossPremiumOCOurShareSignedCummUSD
				   ,0 AS NetPremiumOCOurShareSignedCummOriginal
				   ,0 AS NetPremiumOCOurShareSignedCummUSD
				   ,0 AS GrossPremiumOCOurShareSignedCummOriginalDiff
				   ,0 AS GrossPremiumOCOurShareSignedCummUSDDiff
				   ,0 AS NetPremiumOCOurShareSignedCummOriginalDiff
				   ,0 AS NetPremiumOCOurShareSignedCummUSDDiff
				   FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT
				   WHERE DueDate <= @vdtCurrentDate
				   AND ActualSignedLinePC <> 0





		/****
		SELECT a.AllocationSeq,b.PMAllocationSeq,CAST((CAST(b.PMAllocationSeq AS VARCHAR) + '.' + CAST((CAST(a.AllocationSeq AS INT)) AS VARCHAR)) AS DECIMAL(7,4)),a.lOriginalPolicySectionKey,a.lLiabilityPremiumCcyKey,a.DueDate FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS a
		JOIN

		(
			SELECT lOriginalPolicySectionKey,lLiabilityPremiumCcyKey,DueDate,CAST(MAX(AllocationSeq) AS INT) AS PMAllocationSeq FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			WHERE PremiumBasis IN ('PM')
			GROUP BY lOriginalPolicySectionKey,lLiabilityPremiumCcyKey,DueDate


		)b

		ON a.lOriginalPolicySectionKey=b.lOriginalPolicySectionKey
		AND a.lLiabilityPremiumCcyKey=b.lLiabilityPremiumCcyKey
		AND a.DueDate=b.DueDate
		AND exists (SELECT 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS c
		WHERE a.lOriginalPolicySectionKey=c.lOriginalPolicySectionKey
		AND a.lLiabilityPremiumCcyKey=c.lLiabilityPremiumCcyKey
		AND a.DueDate=b.DueDate
		AND c.PremiumBasis IN ('PM')
		AND c.AllocationSeq > a.AllocationSeq
		AND a.Gross_PremiumOCOurShareSigned < c.Gross_PremiumOCOurShareSigned
		AND c.Gross_PremiumOCOurShareSigned > 0
		)

		WHERE 1=1
		AND PremiumBasis ='AP'
		AND a.Gross_PremiumOCOurShareSigned > 0

		***********************************/


		/****************************************************************************************
		Per recent discussion with Mike, PM should be allocated before AP for positive Amounts
		*****************************************************************************************/


		UPDATE a
		SET a.AllocationSeq=CAST((CAST(b.PMAllocationSeq AS VARCHAR) + '.' + CAST((CAST(a.AllocationSeq AS INT)) AS VARCHAR)) AS DECIMAL(7,4))
		FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS a
		JOIN

		(
			SELECT lOriginalPolicySectionKey,lLiabilityPremiumCcyKey,DueDate,CAST(MAX(AllocationSeq) AS INT) AS PMAllocationSeq FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			WHERE PremiumBasis IN ('PM')
			GROUP BY lOriginalPolicySectionKey,lLiabilityPremiumCcyKey,DueDate


		)b

		ON a.lOriginalPolicySectionKey=b.lOriginalPolicySectionKey
		AND a.lLiabilityPremiumCcyKey=b.lLiabilityPremiumCcyKey
		AND a.DueDate=b.DueDate
		AND exists (SELECT 1 from EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS c
		WHERE a.lOriginalPolicySectionKey=c.lOriginalPolicySectionKey
		AND a.lLiabilityPremiumCcyKey=c.lLiabilityPremiumCcyKey
		AND a.DueDate=b.DueDate
		AND c.PremiumBasis IN ('PM')
		AND c.AllocationSeq > a.AllocationSeq
		AND a.Gross_PremiumOCOurShareSigned < c.Gross_PremiumOCOurShareSigned
		AND c.Gross_PremiumOCOurShareSigned > 0
		)

		WHERE 1=1
		AND PremiumBasis ='AP'
		AND a.Gross_PremiumOCOurShareSigned > 0


		/*************************************
		Get Cash from PolicySigningCash
		**************************************/

		UPDATE PD
		SET GrossCashOriginal=CA.GrossCashOriginal
		,GrossCashUSD=CA.GrossCashUSD
		,NetCashOriginal=CA.NetCashOriginal
		,NetCashUSD=CA.NetCashUSD
		--,CashExchangeRateUSD=CA.CashExchangeRateUSD

		FROM  EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
		JOIN
		(
		SELECT 
			  lOriginalPolicySectionKey
			  ,lOriginalCurrencyKey AS lLiabilityPremiumCcyKey
			  --,dSectionPremiumROE AS CashExchangeRateUSD
			  ,SUM(dAmountGrossOrig) AS GrossCashOriginal
			  ,SUM(dAmountNetOrig) AS  NetCashOriginal
			  ,SUM(dAmountGrossUSD) AS GrossCashUSD
			  ,SUM(dAmountNetUSD) AS NetCashUSD

		  FROM SRC_LLOYDS_DB.dbo.PolicySigningCash
		  WHERE dtActualPaymentDate <=@vdtCurrentDate
		  GROUP BY lOriginalPolicySectionKey,lOriginalCurrencyKey--,dSectionPremiumROE

		)CA

		ON	PD.lOriginalPolicySectionKey=CA.lOriginalPolicySectionKey
		AND PD.lLiabilityPremiumCcyKey=CA.lLiabilityPremiumCcyKey



		/*******************************************
		Find Cumm figures based on AllocationSeq
		*******************************************/


		UPDATE PD

		SET 

		GrossPremiumOCOurShareSignedCummOriginal=(SELECT SUM(Gross_PremiumOCOurShareSigned) FROM 
		EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
		WHERE PDINN.lOriginalPolicySectionKey=PD.lOriginalPolicySectionKey
		AND PDINN.lLiabilityPremiumCcyKey=PD.lLiabilityPremiumCcyKey
		AND PDINN.AllocationSeq <= PD.AllocationSeq),

		NetPremiumOCOurShareSignedCummOriginal=(SELECT SUM(Net_PremiumOCOurShareSigned) FROM 
		EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
		WHERE PDINN.lOriginalPolicySectionKey=PD.lOriginalPolicySectionKey
		AND PDINN.lLiabilityPremiumCcyKey=PD.lLiabilityPremiumCcyKey
		AND PDINN.AllocationSeq <= PD.AllocationSeq),

		GrossPremiumOCOurShareSignedCummUSD=(SELECT SUM(GrossPremiumUSDOurShare_Signed) FROM 
		EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
		WHERE PDINN.lOriginalPolicySectionKey=PD.lOriginalPolicySectionKey
		AND PDINN.lLiabilityPremiumCcyKey=PD.lLiabilityPremiumCcyKey
		AND PDINN.AllocationSeq <= PD.AllocationSeq),

		NetPremiumOCOurShareSignedCummUSD=(SELECT SUM(NetPremiumUSDOurShareSigned) FROM 
		EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PDINN
		WHERE PDINN.lOriginalPolicySectionKey=PD.lOriginalPolicySectionKey
		AND PDINN.lLiabilityPremiumCcyKey=PD.lLiabilityPremiumCcyKey
		AND PDINN.AllocationSeq <= PD.AllocationSeq)

		FROM  EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD


		/********************************************
		Get difference between cummulative and cash
		********************************************/
		UPDATE EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
		SET
		GrossPremiumOCOurShareSignedCummOriginalDiff=GrossCashOriginal-GrossPremiumOCOurShareSignedCummOriginal
		,GrossPremiumOCOurShareSignedCummUSDDiff=GrossCashUSD-GrossPremiumOCOurShareSignedCummUSD
		,NetPremiumOCOurShareSignedCummOriginalDiff=NetCashOriginal-NetPremiumOCOurShareSignedCummOriginal
		,NetPremiumOCOurShareSignedCummUSDDiff=NetCashUSD-NetPremiumOCOurShareSignedCummUSD


		/*****************************************

		*****************************************/


		UPDATE EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
		SET

		GrossAllocatedCashOriginal=ROUND((
		CASE WHEN GrossPremiumOCOurShareSignedCummOriginalDiff >=0 THEN Gross_PremiumOCOurShareSigned
		WHEN GrossPremiumOCOurShareSignedCummOriginalDiff < 0 AND (Gross_PremiumOCOurShareSigned + GrossPremiumOCOurShareSignedCummOriginalDiff)>=0 THEN (Gross_PremiumOCOurShareSigned + GrossPremiumOCOurShareSignedCummOriginalDiff)
		ELSE 0
		END
		),2)

		,GrossAllocatedCashUSD=ROUND((
		CASE WHEN GrossPremiumOCOurShareSignedCummUSDDiff >=0 THEN GrossPremiumUSDOurShare_Signed
		WHEN GrossPremiumOCOurShareSignedCummUSDDiff < 0 AND (GrossPremiumUSDOurShare_Signed + GrossPremiumOCOurShareSignedCummUSDDiff)>=0 THEN (GrossPremiumUSDOurShare_Signed + GrossPremiumOCOurShareSignedCummUSDDiff)
		ELSE 0
		END
		),2)


		,NetAllocatedCashOriginal=ROUND((
		CASE WHEN NetPremiumOCOurShareSignedCummOriginalDiff >=0 THEN Net_PremiumOCOurShareSigned
		WHEN NetPremiumOCOurShareSignedCummOriginalDiff < 0 AND (Net_PremiumOCOurShareSigned + NetPremiumOCOurShareSignedCummOriginalDiff)>=0 THEN (Net_PremiumOCOurShareSigned + NetPremiumOCOurShareSignedCummOriginalDiff)
		ELSE 0
		END
		),2)

		,NetAllocatedCashUSD=ROUND((
		CASE WHEN NetPremiumOCOurShareSignedCummUSDDiff >=0 THEN NetPremiumUSDOurShareSigned
		WHEN NetPremiumOCOurShareSignedCummUSDDiff < 0 AND (NetPremiumUSDOurShareSigned + NetPremiumOCOurShareSignedCummUSDDiff)>=0 THEN (NetPremiumUSDOurShareSigned + NetPremiumOCOurShareSignedCummUSDDiff)
		ELSE 0
		END
		),2)

		UPDATE EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
		SET
		GrossOutstandingDebtOriginal=ROUND((Gross_PremiumOCOurShareSigned-GrossAllocatedCashOriginal),2)
		,GrossOutstandingDebtUSD=ROUND((GrossPremiumUSDOurShare_Signed-GrossAllocatedCashUSD),2)
		,NetOutstandingDebtOriginal=ROUND((Net_PremiumOCOurShareSigned-NetAllocatedCashOriginal),2)
		,NetOutstandingDebtUSD=ROUND((NetPremiumUSDOurShareSigned-NetAllocatedCashUSD),2)


		/**********************************
		Get unallocated cash
		**********************************/



		UPDATE PD

		SET
		GrossUnallocatedCashOriginal= ROUND((CASE WHEN UNC.GrossPremiumOCOurShareSignedCummOriginalDiff > 0 THEN UNC.GrossPremiumOCOurShareSignedCummOriginalDiff ELSE 0 END),2)
		,GrossUnallocatedCashUSD= ROUND((CASE WHEN UNC.GrossPremiumOCOurShareSignedCummUSDDiff > 0 THEN UNC.GrossPremiumOCOurShareSignedCummUSDDiff ELSE 0 END),2)
		,NetUnallocatedCashOriginal= ROUND((CASE WHEN UNC.NetPremiumOCOurShareSignedCummOriginalDiff > 0 THEN UNC.NetPremiumOCOurShareSignedCummOriginalDiff ELSE 0 END),2)
		,NetUnallocatedCashUSD= ROUND((CASE WHEN UNC.NetPremiumOCOurShareSignedCummUSDDiff > 0 THEN UNC.NetPremiumOCOurShareSignedCummUSDDiff  ELSE 0 END),2)

		FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD

		JOIN
		(

		SELECT

		PD.LPolicyLiabilityCustomInstalmentKEY
		,PD.GrossPremiumOCOurShareSignedCummOriginalDiff
		,PD.GrossPremiumOCOurShareSignedCummUSDDiff
		,PD.NetPremiumOCOurShareSignedCummOriginalDiff
		,PD.NetPremiumOCOurShareSignedCummUSDDiff

		FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS PD
		JOIN
		(
			SELECT lOriginalPolicySectionKey,lLiabilityPremiumCcyKey, MAX(AllocationSeq) AS AllocationSeq
			FROM EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS
			GROUP BY lOriginalPolicySectionKey,lLiabilityPremiumCcyKey
		)MAXALLOC
		ON	PD.lOriginalPolicySectionKey=MAXALLOC.lOriginalPolicySectionKey
		AND PD.lLiabilityPremiumCcyKey=MAXALLOC.lLiabilityPremiumCcyKey
		AND PD.AllocationSeq=MAXALLOC.AllocationSeq
		WHERE PD.GrossPremiumOCOurShareSignedCummOriginalDiff > 0 OR GrossPremiumOCOurShareSignedCummUSDDiff > 0 OR NetPremiumOCOurShareSignedCummOriginalDiff > 0 OR NetPremiumOCOurShareSignedCummUSDDiff > 0

		)UNC

		ON	PD.LPolicyLiabilityCustomInstalmentKEY=UNC.LPolicyLiabilityCustomInstalmentKEY




		/**********************************************
		UPDATE Policy Debt lookup table

		***********************************************/

		UPDATE LKP

		SET GrossAllocatedCashOriginal=STG.GrossAllocatedCashOriginal
		,GrossAllocatedCashUSD=STG.GrossAllocatedCashUSD
		,NetAllocatedCashOriginal=STG.NetAllocatedCashOriginal
		,NetAllocatedCashUSD=STG.NetAllocatedCashUSD
		,GrossUnallocatedCashOriginal=STG.GrossUnallocatedCashOriginal
		,GrossUnallocatedCashUSD=STG.GrossUnallocatedCashUSD
		,NetUnallocatedCashOriginal=STG.NetUnallocatedCashOriginal
		,NetUnallocatedCashUSD=STG.NetUnallocatedCashUSD


		FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT LKP
		JOIN EDW_Staging.dbo.STG_Lookup_Lloyds_Policy_Debt_LLYDS STG
		ON LKP.LPolicyLiabilityCustomInstalmentKEY=STG.LPolicyLiabilityCustomInstalmentKEY





		UPDATE EDW_PREPROD.dbo.LOOKUP_LLOYDS_POLICY_DEBT 
		SET
		GrossOutstandingDebtOriginal=ROUND((GrossPremiumOCOurShareReporting-GrossAllocatedCashOriginal),2)
		,GrossOutstandingDebtUSD=ROUND((GrossPremiumUSDOurShareReporting-GrossAllocatedCashUSD),2)
		,NetOutstandingDebtOriginal=ROUND((NetPremiumOCOurShareReporting-NetAllocatedCashOriginal),2)
		,NetOutstandingDebtUSD=ROUND((NetPremiumUSDOurShareReporting-NetAllocatedCashUSD),2)


		/*****************************************
		 Added by rmotiani 09/10/2010
		 Table required for Lloyds  Claim View
 
		*****************************************/

		IF EXISTS (SELECT * FROM EDW_PREPROD.dbo.sysobjects WHERE name = 'LOOKUP_LLOYDS_CLAIM')
		DROP TABLE EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM

		SELECT * INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_CLAIM
		FROM SRC_LLOYDS_DB.SSIS.vw_LLYDS_LKP_Claim 


		/*** testing insert ***/
		INSERT  INTO EDW_PREPROD.dbo.tbl_lookup_lloyds_limits
                ( policy_number ,
                  section_reference ,
                  risk_location_country_code ,
                  risk_location_country_name ,
                  coverage_code ,
                  coverage_name ,
                  limit_basis_code ,
                  limit_basis_name ,
                  limit_currency_code ,
                  limit_exchange_rate ,
                  limit_amount ,
                  exposure_written ,
                  exposure_signed ,
                  exposure_reported ,
                  excess_basis_code ,
                  excess_basis_name ,
                  excess_amount ,
                  deductible_basis_code ,
                  deductible_basis_name ,
                  deductible_amount ,
                  section_entered_date ,
                  is_exposure_included ,
                  is_max_exposure_included,
				  excess_ccy,
				  excess_roe
                )
			VALUES ('P88888A14A','P88888A14AA','AUSTR','AUSTRALIA','AOP','Any Other Peril','AOC','Any one claim','AUD',0.88888,0.88888,0.88888,0.88888,0.88888,'AOC','Any one claim',0.88888,'AOC','Any one claim',8.88888,GETDATE(),1,1,'AUD',0.88888)			

		/*** CODE END   ***/
						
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
 

 

 

























