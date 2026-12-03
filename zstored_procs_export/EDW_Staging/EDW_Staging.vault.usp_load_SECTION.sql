-- Database: EDW_Staging
-- Schema: vault
-- Procedure: usp_load_SECTION

CREATE  PROCEDURE [VAULT].[usp_load_SECTION]  
AS

   /*****************************************************************************
	**		Name:	VAULT.usp_load_SECTION
	**		Desc:	adding sections 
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

		/*Set Source Key*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key 
		FROM insight.dbo.sources WITH (NOLOCK) 
		WHERE source_name = 'VAULT';
        
		/*delete table before load*/
		DELETE EDW_Staging.Vault.Section 
		WHERE source_key = @source_key 	
		
        INSERT  INTO EDW_Staging.VAULT.Section
                ( 
				  PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate,
				  source_key
                )
          
		select 				  PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate,
				  @source_key AS source_key
				    
FROM  (
         SELECT  DISTINCT 
	         ROW_NUMBER() OVER ( PARTITION BY p.PolicyNumber +'_'+ ISNULL(CAST(CAST(GenericInstanceNumber AS VARCHAR(5)) AS VARCHAR(5)),0) ORDER BY p.GenericTransactionID DESC ) AS is_current ,
				 p.PolicyNumber AS PolicyCode ,
                p.PolicyNumber +'_'+ ISNULL(CAST(CAST(GenericInstanceNumber AS VARCHAR(5)) AS VARCHAR(5)),0)
 AS SectionCode , --PY: upto 99 sections - Vault has policy as sections, change logic if required
				lob.Productcode  AS SectionName , --Product_Description
                'Current' AS SectionStatus ,
                '-9999' AS SectionType , 
               PolicyEffectiveDate AS SectionStartDate
              
        FROM  
			AW_SRC.VAULT.Submission p
			 INNER JOIN  (SELECT PolicyNumber,  GenericTransactionID   FROM  AW_SRC.VAULT.Submission S  WHERE Row_Status='Processed' 
			GROUP BY PolicyNumber,  GenericTransactionID) F ON   p.PolicyNumber = F.PolicyNumber
			INNER join AW_SRC.VAULT.Coveragetrx c ON c.GenericTransactionID = F.GenericTransactionID 
		LEFT JOIN
				( SELECT  DISTINCT ProductCode,ProductName  FROM DM_DataStandard.VAULT.MAP_VAULT_LOB )  lob 
		ON 
			lob.ProductName = p.ProductCode
			WHERE P.Row_Status='Processed'  AND p.Inserted_Date >GETDATE()-75
			) SEC where is_current=1	
	   ORDER BY PolicyCode 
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







