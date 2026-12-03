-- Database: EDW_Staging
-- Schema: vault
-- Procedure: usp_load_COVERAGE


CREATE  PROCEDURE [VAULT].[usp_load_COVERAGE] 
AS

/*****************************************************************************
	**		Name:	[VAULT].[usp_load_COVERAGE]
	**		Desc:	Add coverages
	        Designer: Priyanka Yadav
			Date: Feb 2018
	**      Modifier:
	**
******************************************************************************/   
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

        BEGIN TRANSACTION; 

		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'VAULT';

		DELETE  EDW_Staging.Vault.Coverage
        WHERE   source_key = @source_key 

		INSERT  INTO EDW_Staging.Vault.Coverage
                ( PolicyCode ,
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
				  Deductible1,
				  Deductible1USD,
				  Deductible2,
				  Deductible2USD,
                  COV_ProductCode ,
                  class ,
				  Limit2,
                  source_key
                )

				/* PY: considering Vault will have USD amounts*/

										--Policy Risk Coverage codes--
				


			select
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
				  Deductible1,
				  Deductible1USD,
				  Deductible2,
				  Deductible2USD,
                  COV_ProductCode ,
                  class ,
				  Limit2,
                  @source_key AS source_key 
	FROM (
	SELECT  distinct 
	               ROW_NUMBER() OVER ( PARTITION BY p.PolicyNumber ORDER BY p.PolicyEffectiveDate DESC ) AS is_current ,
                   'VAULT'+ p.PolicyNumber AS PolicyCode ,
					p.PolicyNumber+'_01' AS SectionCode ,
					p.PolicyNumber+'_00001_01' AS SectionDetailCode , --PY: Assuming Vault will have one coverage per policy
					p.PolicyNumber+'_00001_01'AS CoverageCode ,
					'000'  AS CoverageEndorsementNumber ,
					lob.ProductName AS CoverageName ,
					'Uncoded' AS CoverageType ,
					'Uncoded' AS CoverageCategory ,
					p.PolicyEffectiveDate AS CoverageEndorsementStartDate ,
					p.PolicyExpirationDate AS CoverageEndorsementEndDate ,
					COALESCE(p.LastUpdatedDate,p.Inserted_Date) AS Kalido_TransactionDateTime ,
					'USD'  AS CoverageOrigCurrency ,
					'USD'  AS Deductible1Currency ,
					'USD'  AS Deductible2Currency ,
					p.PremiumFinanced AS Premium ,  --Not coming from Vault
					p.PremiumFinanced AS PremiumUSD ,
					NULL AS ExchangeRate ,
					p.PerClaimLimit AS LimitAmount ,
					p.PerClaimLimit AS LimitAmountUSD ,
					p.PerClaimDeductible AS Deductible1,
					p.PerClaimDeductible AS Deductible1USD,
					p.AggregateDeductible AS Deductible2,
					p.PerClaimDeductible AS Deductible2USD,
					lob.Productcode AS Cov_ProductCode ,
					lob.Productcode  AS Class ,
					p.AggregateLimit AS Limit2
					
				FROM      
					AW_SRC.VAULT.Submission p
				LEFT JOIN
					DM_DataStandard.VAULT.MAP_VAULT_LOB lob 
				ON 
					lob.ProductName= p.ProductCode WHERE Row_Status='Processed'
					) Cov
					where is_current=1
				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		
		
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


