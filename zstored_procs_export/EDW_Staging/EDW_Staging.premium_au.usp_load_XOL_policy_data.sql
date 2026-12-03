-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_XOL_policy_data


CREATE PROCEDURE premium_au.usp_load_XOL_policy_data
AS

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

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM AUSTRALIA';
	


	   DELETE p 
	   FROM EDW_Staging.premium_au.policy AS p 
	   WHERE p.source_key = @source_key AND p.ProductCode ='RI' AND p.PolicySubProduct ='Treaty'
	   AND EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS WHERE p.source_key = TPMS.source_key AND 'PAU' + UPPER(CAST(tpms.TreatyCode AS VARCHAR(20))) = PolicyCode AND tpms.is_xol =1) ;

        BEGIN TRANSACTION; 
			

        INSERT  INTO EDW_Staging.premium_au.policy (PolicyCode,
                            PolicyName,
                            PolicyEndorsementNumber,
                            MasterEndorsementStartDate,
                            MasterEndorsementEndDate,
                            Kalido_TransactionDateTime,
                            PolicyReferenceID,
                            PolicyRenewalOf,
                            LastUpdatedDate,
                            AWAC_Percent_Share,
                            Commission_Percent,
                            ReasonCode,
                            CancellationTermsCode,
                            ProductCode,
                            PolicyTermCode,
                            PolicyFormCode,
                            BranchCode,
                            PolicyCoverageTypeCode,
                            InwardOutwardCode,
                            PolicyTypeCode,
                            NewRenewalCode,
                            InstallmentFrequencyCode,
                            PolicyStatusCode,
                            PolicyRecordTypeCode,
                            CountryOfOriginCode,
                            NoOfInstallmentsCode,
                            Employee_UnderwriterCode,
                            Employee_UACode,
                            BrokerContact_BrokerCode,
                            BrokerContact_OrigBrokerCode,
                            Company_BrokerCode,
                            Company_InsuredCode,
                            Company_AssuredCode,
                            Company_ReAssuredCode,
                            Company_RSCBrokerCode,
                            Company_OriginatingBrokerCode,
                            CompanyCaptiveCode,
                            LOBCode,
                            PolicyInceptionDate,
                            PolicyExpiryDate,
                            PolicyWrittenDate,
                            UnderwritingYear,
                            PolicyInternalStatusCode,
                            PLCY_RENEW_BUS_CD,
                            PLCY_ASSMD_DIRECT_CD,
                            DEPT_CD,
                            SKELETON_CD,
                            AUTH_CD,
                            DateRecieved,
                            BoundDate,
                            DateQuoted,
                            PendingLitDate,
                            LineOfBusinessCode,
                            PUCCode,
                            SectionCode,
                            FET_Percent,
                            Other_Percent,
                            Tax_Percent,
                            Comm_Percent,
                            RSC_Comm_Percent,
                            RI_Override_Percent,
                            IPT_Tax_Flat_Amount,
                            HQ_State,
                            HQ_Country,
                            HQ_Region,
                            LossAdjusterCode,
                            AdmittedFlag,
                            ICP,
                            ICP_FLAG,
                            USBusType,
                            USBusTypeFlag,
                            PolicySource,
                            PolicySubProduct,
							source_key,
                            SIF_OIF,
                            Quote_Flag,
							TestingPeriod,
							MaintenancePeriod
							)
		/*--  RI Policy Code for Treaty Policies --*/
        SELECT	DISTINCT
                REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                PolicyName ,
                PolicyEndorsementNumber ,
                MasterEndorsementStartDate ,
                MasterEndorsementEndDate ,
                Kalido_TransactionDatetime ,
                REPLACE(PolicyReferenceID, ' ', '') AS PolicyReferenceID ,
                REPLACE(PolicyRenewalOf, ' ', '') AS PolicyRenewalOf ,
                LastUpdatedDate ,
                AWAC_Percent_Share ,
                Commission_Percent ,
                ReasonCode ,
                CancellationTermsCode ,
                ProductCode ,
                PolicyTermCode ,
                PolicyFormCode ,
                BranchCode ,
                PolicyCoverageTypeCode ,
                InwardOutwardCode ,
                PolicyTypeCode ,
                NewRenewalCode ,
                InstallmentFrequencyCode ,
                PolicyStatusCode ,
                PolicyRecordTypeCode ,
                CountryOfOriginCode ,
                NoOfInstallmentsCode ,
                Employee_UnderwriterCode ,
                Employee_UACode ,
                BrokerContact_BrokerCode ,
                BrokerContact_OrigBrokerCode ,
                Company_BrokerCode ,
                Company_InsuredCode ,
				Company_AssuredCode ,
                Company_ReAssuredCode ,
                Company_RSCBrokerCode ,
                Company_OriginatingBrokerCode ,
                CompanyCaptiveCode ,
                LOBCode ,
                PolicyInceptionDate ,
                PolicyExpiryDate ,
                PolicyWrittenDate ,
                UnderwritingYear ,
                PolicyInternalStatusCode ,
                PLCY_RENEW_BUS_CD ,
                PLCY_ASSMD_DIRECT_CD ,
                DEPT_CD ,
                SKELETON_CD ,
                AUTH_CD ,
                DateRecieved ,
                BoundDate ,
                DateQuoted ,
                PendingLitDate ,
                LineOfBusinessCode ,
                PUCCode ,
                SectionCode ,
                FET_Percent ,
                Other_Percent ,
                Tax_Percent ,
                Comm_Percent ,
                RSC_Comm_Percent ,
                RI_Override_Percent ,
                IPT_Tax_Flat_Amount ,
                HQ_State ,
                HQ_Country ,
                HQ_Region ,
				LossAdjusterCode,
                AdmittedFlag ,
                ICP ,
                ICP_FLAG ,
                USBusType ,
                USBusTypeFlag ,
                PolicySource ,
                PolicySubProduct ,
				@source_key,
				SIF_OIF ,
				Quote_flag ,
				TestingPeriod ,
				MaintenancePeriod                 
        FROM    ( SELECT    DISTINCT
							'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                            tty.TreatyName AS PolicyName ,
                            0 AS PolicyEndorsementNumber ,
                            tty.comdat AS MasterEndorsementStartDate ,
                            tty.terdat AS MasterEndorsementEndDate ,
                            tty.comdat AS Kalido_TransactionDatetime ,
                            tty.TreatyCode AS PolicyReferenceID ,
                            'NewPolicy' AS PolicyRenewalOf ,
                            tty.comdat AS LastUpdatedDate ,
                            '0.00' AS AWAC_Percent_Share ,
                            '0.00' AS [Commission_Percent] ,
                            '-9999' AS ReasonCode ,
                            '-9999' AS CancellationTermsCode ,
                            'RI' AS ProductCode ,
                           DATEDIFF(MONTH, tty.comdat, tty.terdat) AS PolicyTermCode ,
                            '-9999' AS PolicyFormCode ,
                            'SINGAST' AS BranchCode ,
                            'QSH' AS PolicyCoverageTypeCode ,
                            '2' AS InwardOutwardCode ,
                            'TTY' AS PolicyTypeCode ,
                            -9999 AS NewRenewalCode ,
                            '01' AS InstallmentFrequencyCode ,
                            '-9999' AS PolicyStatusCode ,
                            1 AS PolicyRecordTypeCode ,
							'AUSTR' AS CountryOfOriginCode ,
                            '-9999' AS NoOfInstallmentsCode ,
                            '-9999' AS Employee_UnderwriterCode ,
                            '-9999' AS Employee_UACode ,
                            '-9999' AS BrokerContact_BrokerCode ,
                            '-9999' AS BrokerContact_OrigBrokerCode ,
                            '-9999' AS Company_BrokerCode ,
                            'AWOZ' AS Company_InsuredCode ,
							'AWOZ' AS Company_AssuredCode ,
							'-9999' AS Company_ReAssuredCode ,
                            '-9999' AS Company_RSCBrokerCode ,
                            '-9999' AS Company_OriginatingBrokerCode ,
                            '-9999' AS CompanyCaptiveCode ,
                            '-9999' AS LOBCode ,
                            tty.comdat AS PolicyInceptionDate ,
                            tty.terdat AS PolicyExpiryDate ,
                            tty.comdat AS PolicyWrittenDate ,
                            YEAR(tty.comdat) AS UnderwritingYear ,
                            '1' AS PolicyInternalStatusCode ,
                            '-9999' AS PLCY_RENEW_BUS_CD ,
							'-9999' AS PLCY_ASSMD_DIRECT_CD ,
                            '-9999' AS DEPT_CD ,
                            '-9999' AS SKELETON_CD ,
                            '-9999' AS AUTH_CD ,
                            CAST('1900-01-01' AS DATE) AS DateRecieved ,
                            CAST('1900-01-01' AS DATE) AS BoundDate ,
                            CAST('1900-01-01' AS DATE) AS DateQuoted ,
                            CAST('1900-01-01' AS DATE) AS PendingLitDate ,
                            '-9999' AS LineOfBusinessCode ,
                            '-9999' AS PUCCode ,
                            '-9999' AS SectionCode ,
                            '-9999' AS FET_Percent ,
                            '-9999' AS Other_Percent ,
                            '-9999' AS Tax_Percent ,
                            '-9999' AS Comm_Percent ,
                            '-9999' AS RSC_Comm_Percent ,
                            '-9999' AS RI_Override_Percent ,
                            '-9999' AS IPT_Tax_Flat_Amount ,
                            '-9999' AS HQ_State ,
                            '-9999' AS HQ_Country ,
                            '-9999' AS HQ_Region ,
							'-9999' AS LossAdjusterCode,
                            'Uncoded' AS AdmittedFlag ,
                            0 AS ICP ,
                            'Uncoded' AS ICP_FLAG ,
                            'International' AS USBusType ,
                            'I' AS USBusTypeFlag ,
                            'PREMIUM' AS PolicySource ,
                            'Treaty' AS PolicySubProduct ,
							NULL AS SIF_OIF , -- not used for AU
                            0 AS  Quote_flag ,
                            0 AS TestingPeriod,
							0.00 AS MaintenancePeriod 
                   FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
				   INNER JOIN AW_SRC.premium_australia.clm101 AS C1 ON tty.TreatyCode = c1.xolno
				   INNER JOIN AW_SRC.premium_australia.clm100 AS C ON c.claim = c1.claim

			 		WHERE  tty.source_key = @source_key
					AND tty.is_xol = 1
		        ) AS a
				;

       DELETE p
--SELECT * 
FROM EDW_Staging.premium_au.Section AS p
WHERE p.source_key = @source_key
AND EXISTS
(
    SELECT 1
    FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS
    WHERE p.source_key = TPMS.source_key
          AND 'PAU' + UPPER(CAST(tpms.TreatyCode AS VARCHAR(20))) + '01' = p.SectionCode
          AND TPMS.is_xol = 1
);

                            
  INSERT INTO EDW_Staging.premium_au.Section
  (
      PolicyCode,
      SectionCode,
      SectionName,
      SectionStatus,
      SectionType,
      SectionStartDate,
      source_key
  )
SELECT DISTINCT 'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode,
			  'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode,									
	          'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionName,
	           'Current' SectionStatus,
	           '-9999' AS SectionType,
	           CAST(tty.comdat AS DATETIME) AS SectionStartDate,
	           @source_key source_key
	   FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
				   INNER JOIN AW_SRC.premium_australia.clm101 AS C1 ON tty.TreatyCode = c1.xolno
				   INNER JOIN AW_SRC.premium_australia.clm100 AS C ON c.claim = c1.claim

			 		WHERE  tty.source_key = @source_key
					AND tty.is_xol = 1;

 DELETE sd FROM EDW_Staging.premium_au.sectiondetail AS sd WHERE sd.source_key = @source_key
AND EXISTS
(
    SELECT 1
    FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS
    WHERE sd.source_key = TPMS.source_key
          AND 'PAU' + UPPER(CAST(tpms.TreatyCode AS VARCHAR(20))) + '01001' = sd.SectionDetailCode
          AND TPMS.is_xol = 1
);
  INSERT  INTO EDW_Staging.premium_au.sectiondetail
                ( PolicyCode ,
                  SectionCode ,
                  SectionDetailCode ,
                  SectionDetailName ,
                  SectionDetailEndorsementNumber ,
                  SectionDetailEndorsementStartDate ,
                  SectionDetailEndorsementEndDate ,
                  Kalido_TransactionDateTime ,
                  TIV ,
                  TIV_ExchangeRate ,
                  Occurrence_Limit ,
                  Occurrence_ExchangeRate ,
                  Aggregate_Liability_Limit ,
                  Aggregate_Liability_ExchangeRate ,
                  Aggregate_Sublimit_Amount ,
                  Aggregate_Sublimit_ExchangeRate ,
                  ProductCode ,
                  LOBCode ,
                  Industry_Class ,
                  PUCCode,
				  PLCY_SD_RSK_LOC_CD,
				  PLCY_SD_AREA_2_CD,
				  PLCY_SD_AREA_3_CD,
				  source_key
                )
	SELECT  DISTINCT
					'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                    'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
					'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
					'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailName ,
                    '001' AS SectionDetailEndorsementEndDate ,
					tty.comdat AS SectionDetailEndorsementStartDate ,
					tty.terdat AS SectionDetailEndorsementEndDate ,
					tty.comdat AS Kalido_TransactionDateTime ,
					0.00 AS TIV,
					1.00  AS TIV_ExchangeRate ,
					0.00 AS Occurence_Limit,
					1.00 AS Occurrence_ExchangeRate ,
					0.00 AS Aggregate_Liability_Limit,
					1.00  AS Aggregate_Liability_ExchangeRate ,
					0.00 AS Total_AWAC_G_Lim,
					'-9999'  AS OriginalCurrency  ,
					'-9999' AS ProductCode ,
					'-9999' AS LOBCode ,
					'-9999' AS Industry_Class ,
					'-9999' AS PUCCode,
					'ASIA' AS PLCY_SD_RSK_LOC_CD,
					'SINGAST' AS PLCY_SD_AREA_2_CD,
					'-9999' AS PLCY_SD_AREA_3_CD,
					@source_key
            FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
				   INNER JOIN AW_SRC.premium_australia.clm101 AS C1 ON tty.TreatyCode = c1.xolno
				   INNER JOIN AW_SRC.premium_australia.clm100 AS C ON c.claim = c1.claim

			 		WHERE  tty.source_key = @source_key
					AND tty.is_xol = 1;
				

DELETE c
FROM EDW_Staging.premium_au.coverage AS c
WHERE c.source_key = 5
AND c.PolicyCode LIKE '%PAU%'
AND EXISTS
(
    SELECT 1
    FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS TPMS
    WHERE c.source_key = TPMS.source_key
          AND 'PAU' + UPPER(CAST(tpms.TreatyCode AS VARCHAR(20))) + '01001001' = c.CoverageCode
          AND TPMS.is_xol = 1
);

INSERT INTO EDW_Staging.premium_au.coverage
(
    PolicyCode ,
                  SectionCode ,
                  SectionDetailCode ,
                  CoverageCode ,
                  CoverageEndorsementNumber ,
                  CoverageName ,
                  CoverageType ,
                  CoverageCategory ,
                  CoverageEndorsementStartDate ,
                  CoverageEndorsementEndDate ,
                  Kalido_TransactionDateTime ,
                  CoverageOrigCurrency ,
                  Deductible1Currency ,
                  Deductible2Currency ,
                  Premium ,
                  PremiumUSD ,
                  ExchangeRate ,
                  LimitAmount ,
                  LimitAmountUSD ,
                  COV_ProductCode ,
                  class,
				  source_key
)
SELECT  DISTINCT
		 'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
         'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
		 'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
		 'PAU' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01001001' AS CoverageCode ,
          '001' AS CoverageEndorsementNumber ,
          'Premium XOL Treaty: ' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) CoverageName ,
          'Reinsurance' AS CoverageType ,
          'INT' AS CoverageCategory ,
          tty.comdat AS CoverageEndorsementStartDate ,
		  tty.terdat AS CoverageEndorsementEndDate ,
          tty.comdat AS Kalido_TransactionDateTime ,
          'AUD' AS CoverageOrigCurrency , -- Singapore Reporting currency
          'AUD' AS Deductible1Currency ,
          'AUD' AS Deductible2Currency ,
          0 AS Premium ,
          0 AS PremiumUSD ,
          1 AS ExchangeRate ,
          0 AS LimitAmount ,
          0 AS LimitAmountUSD ,
          '-9999' AS COV_ProductCode ,
          '-9999' AS class,
		@source_key 
            FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
				   INNER JOIN AW_SRC.premium_australia.clm101 AS C1 ON tty.TreatyCode = c1.xolno
				   INNER JOIN AW_SRC.premium_australia.clm100 AS C ON c.claim = c1.claim

			 		WHERE  tty.source_key = @source_key
					AND tty.is_xol = 1;
        SET @vn_rows_processed = ROWCOUNT_BIG();

				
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
