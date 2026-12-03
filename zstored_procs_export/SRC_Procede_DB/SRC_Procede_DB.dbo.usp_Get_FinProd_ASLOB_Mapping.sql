-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Get_FinProd_ASLOB_Mapping


CREATE Procedure [dbo].[usp_Get_FinProd_ASLOB_Mapping]
AS
/*
*************************************************************************************************
* Database Name: SRC_PROCEDE_DB
* Procedure Name: DBO.[usp_Get_FinProd_ASLOB_Mapping]
* Description: Gets the mapping between FinProd and ASLOB using Darwin Function
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec DBO.[usp_Get_FinProd_ASLOB_Mapping]
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 03/12/12	Vikram Bade			1.00			Initial Script
* 09/22/15	Tom Quinn			2.00			Revised logic to add date component
* 01/08/16	MAS				3.00			Changed the data for date component
* 11/21/24	Tom Pickrell			4.00			update transaction aslob 090 to 091
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/

	SET NOCOUNT ON
	SET ANSI_NULLS ON
	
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
		--Declare Variables
		Declare @retAslob Varchar(10)
		Declare @Id Int
		Declare @strFinProd Varchar(25)
		
		Declare @strQuery1 nVarchar(MAX)
		-- tq
		Declare @strQuery Varchar(200)
		DECLARE @strDate NVARCHAR(200)
		-- mas DECLARE @d DATETIME = GETDATE();
		DECLARE @d DATETIME = '12/31/2012' ;
		SET @strDate  =  FORMAT( @d, 'dd-MM-yyyy', 'en-US' ) 
		-- tq
		DECLARE @ProductTotals TABLE 
		(
		  position int IDENTITY PRIMARY KEY,
		  FinProdGroup Varchar(25),
		  ASLOB Varchar(10),
		  Processed Int Default (0)
		)
		DECLARE @ASL TABLE 
		(
		  ASLOB Varchar(10)
		)

	SET @vn_error = 0
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
		SET @vn_rows_processed = 0
		SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION
		BEGIN
	
			--First,  Clean up the table before reloading it
			Truncate Table dbo.[MAP_FINPROD_ASLOB]
			
			--Get Distinct Fin Prod Groups
			Insert Into @ProductTotals(FinProdGroup)
				Select Distinct Financial_Product_Grp from EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE

			--Loop through distinct Fin Prod Groups and get the ASLOB from Dragon Function
			While (Select Count(*) From @ProductTotals Where Processed = 0) > 0 
			Begin     
				--Pick one fin Prod at a time.
				 Select Top 1 @Id = position,@strFinProd=FinProdGroup From @ProductTotals Where Processed = 0      --Do some processing here 
				 
				 --Build the Dragon Query and also for OPENQUERY
				 --Select @strQuery = '''select dw_st.get_aslob(''''' + @strFinProd + ''''') ASLOB from dual'''
				 SELECT  @strQuery = '''select dw_st.get_aslob(''''' + @strFinProd + ''''',''''' + @strDate + ''''') ASLOB from dual''';
				 set @strQuery1 = 'select * from OPENQUERY( DRAGON, ' + @strQuery + ')'
				 
				 --Insert into Temp Table the ASLOB Returned
				 Insert Into @ASL(ASLOB)
				 exec sp_executesql @strQuery1
				
				 --Update the table with the ASLOB received
				 Update @ProductTotals Set Processed = 1,ASLOB=(Select ASLOB from @ASL) Where FinProdGroup=@strFinProd and position = @Id  
				
				--Clean Temp Table
				Delete From @ASL
			End

			Insert Into [SRC_PROCEDE_DB].dbo.[MAP_FINPROD_ASLOB](FinProdGrp,ASLOB)
			Select FinProdGroup,ASLOB From @ProductTotals

			update [SRC_Procede_DB].[dbo].[MAP_FINPROD_ASLOB]
			set ASLOB = '091'
			where ASLOB = '090'

		END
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

