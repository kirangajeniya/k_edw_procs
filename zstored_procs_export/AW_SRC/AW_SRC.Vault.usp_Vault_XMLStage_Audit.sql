-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Vault_XMLStage_Audit


CREATE PROCEDURE  [Vault].[usp_Vault_XMLStage_Audit] 
AS 
 /*****************************************************************************
	**		Name:	VAULT.usp_Vault_XMLStage_Audit
	**		Desc:	Load XML stage Load counts
	        Designer: Puneet Rana
			Date: Nov 2018
	**      Modifier:
	**
	******************************************************************************/

    SET NOCOUNT ON
	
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

		TRUNCATE TABLE AW_SRC.Vault.Vault_XMLStaging_Audit


		IF OBJECT_ID('tempdb..#Vault_Staging_Audit') IS NOT NULL
	    BEGIN
	    DROP TABLE #Vault_Staging_Audit
	    END



    Select * into   #Vault_Staging_Audit from (
    Select 
	      'Account' TableName
		  ,FileId
		  ,count(1) Cnt
		  ,Inserted_Date
		  ,FileName  
           from  AW_SRC.VAULT.Account Acct
		   group by FileId
		           ,Inserted_Date
		           ,FileName  
   union all
         Select 
	      'Submission' TableName
		  ,FileId
		  ,count(1) Cnt
		  ,Inserted_Date
		  ,FileName  
           from  AW_SRC.VAULT.Submission Sub
		   group by FileId
		           ,Inserted_Date
		           ,FileName   
	union all

    Select 
	      'Transactions' TableName
		  ,FileId
		  ,count(1) Cnt
		  ,Inserted_Date
		  ,FileName  
           from  AW_SRC.VAULT.Transactions Trx
		   group by FileId
		           ,Inserted_Date
		           ,FileName   
	union all

    Select 
	      'Producer' TableName
		  ,FileId
		  ,count(1) Cnt
		  ,Inserted_Date
		  ,FileName  
           from  AW_SRC.VAULT.Producer Prd
		   group by FileId
		           ,Inserted_Date
		           ,FileName   
	union all

    Select 
	      'Producer_Contact' TableName
		  ,FileId
		  ,count(1) Cnt
		  ,Inserted_Date
		  ,FileName  
           from  AW_SRC.VAULT.Producer_Contact PrdCon
		   group by FileId
		           ,Inserted_Date
		           ,FileName 
 
			)T


		

		INSERT INTO AW_SRC.Vault.Vault_XMLStaging_Audit
		(
		 FileId 
		,Insereteddate 
		,[FileName] 
		,Account 
		,Submission 
		,Transactions 
		,Producer 
		,Producer_Contact 
		
		)
		
				SELECT XMLStagePivot.* FROM 
 
		(SELECT 
			TableName,
			FileId,
			Cnt,
			convert(varchar(10), Inserted_Date, 101) Inserted_Date,
			FileName
		FROM 
			#Vault_Staging_Audit
		)
		AS XMLStage 
		PIVOT(
			sum(Cnt)
			FOR TableName IN ([Account],[Submission],[Transactions],[Producer],[Producer_Contact])
		) AS XMLStagePivot
		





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

        SET @vs_user_message = 'Error: Loading table_name between '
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

 END CATCH;	


