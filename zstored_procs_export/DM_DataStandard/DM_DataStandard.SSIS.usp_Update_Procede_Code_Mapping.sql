-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Update_Procede_Code_Mapping


CREATE Procedure [SSIS].[usp_Update_Procede_Code_Mapping]
	(
		@strMappingTable Varchar(25),
		@strEDWCodeValue Varchar(50),
		@strProcedeCodeValue Varchar(50),
		@strProcedeCodeDesc Varchar(255)
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Update_Procede_Code_Mapping
* Description: Updates the Procede Mappings with EDW based on the email
* Input Parameters:	
		@StatusDate 
* Output Parameters: @strEmailSubject, @strEmailBody -- Output Parameters

Execution:
	Exec usp_Get_Procede_Codes_Status <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/09/12	Vikram Bade			1.00			Initial Procedure Development
* 08/07/12	Vikram Bade			1.09			Added Geographic Area Mapping
* 09/27/12	Vikram Bade			1.10			Added ASLOB Mapping
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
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
	--Declare Variables
	Declare @intRetVal Int
	Declare @intCheck Int
	Set @intCheck = 0
	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION


				--Insert Into @RSCountTable(MappingTable) Values('Product Line Hierarchy')
				
		If @strMappingTable = 'Branch'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
				--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.Branch Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.Branch(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.BranchMap Set ProcedeBranchCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where BranchCode=@strEDWCodeValue And ProcedeBranchCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End
		
		
		If @strMappingTable = 'Catastrophe'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.Catastrophe Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.Catastrophe(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
						
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CatastropheMap Set ProcedeCatastropheCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CatastropheCode=@strEDWCodeValue And ProcedeCatastropheCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End
				
		If @strMappingTable = 'Country'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.Country Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.Country(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CountryMap Set ProcedeCountryCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CountryCode=@strEDWCodeValue And ProcedeCountryCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End
		
		If @strMappingTable = 'Coverage Line'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.CoverageLine Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin				
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.CoverageLine(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CoverageLineMap Set ProcedeCoverageLineCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CoverageLineCode=@strEDWCodeValue And ProcedeCoverageLineCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Coverage Sub Line'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.CoverageSubLine Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.CoverageSubLine(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End	
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CoverageSubLineMap Set ProcedeCoverageSubLineCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CoverageSubLineCode=@strEDWCodeValue And ProcedeCoverageSubLineCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Currency'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.Currency Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin				
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.Currency(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CurrencyMap Set ProcedeCurrencyCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CurrencyCode=@strEDWCodeValue And ProcedeCurrencyCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Region'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.Region Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin				
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.Region(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.RegionMap Set ProcedeRegionCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where RegionCode=@strEDWCodeValue And ProcedeRegionCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Legal Entity'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.LegalEntity Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.LegalEntity(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
						
				--Update the Mapping of Procede Cause of Loss
				Update Procede.LegalEntityMap Set ProcedeLegalEntityCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where LegalEntityCode=@strEDWCodeValue And ProcedeLegalEntityCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End
		
		If @strMappingTable = 'Cause Of Loss'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.CauseOfLoss Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin
				--Add new Cause of Loss to Procede Table
				Insert Into Procede.CauseOfLoss(CodeValue,Description,Active)
					Values
						(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.CauseOfLossMap Set ProcedeCauseOfLossCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where CauseOfLossCode=@strEDWCodeValue And ProcedeCauseOfLossCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End

		If @strMappingTable = 'Product Line'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.ProductLine Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin				
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.ProductLine(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.ProductLineMap Set ProcedeProductLineCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where ProductLineCode=@strEDWCodeValue And ProcedeProductLineCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Profit Center'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.ProfitCenter Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.ProfitCenter(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.ProfitCenterMap Set ProcedeProfitCenterCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where ProfitCenterCode=@strEDWCodeValue And ProcedeProfitCenterCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End			
		


				
		If @strMappingTable = 'Risk Type'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.RiskType Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin				
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.RiskType(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.RiskTypeMap Set ProcedeRiskTypeCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where RiskTypeCode=@strEDWCodeValue And ProcedeRiskTypeCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
				
		If @strMappingTable = 'State'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.State Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.State(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.StateMap Set ProcedeStateCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where StateCode=@strEDWCodeValue And ProcedeStateCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
		
		If @strMappingTable = 'Transaction Type'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.TransactionType Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.TransactionType(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.TransactionTypeMap Set ProcedeTransactionTypeCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where TransactionTypeCode=@strEDWCodeValue And ProcedeTransactionTypeCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End	
			
		If @strMappingTable = 'Geographic Area'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.GeographicArea Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.GeographicArea(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.GeographicAreaMap Set ProcedeGeographicAreaCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where GeographicAreaCode=@strEDWCodeValue And ProcedeGeographicAreaCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End
		
		
		If @strMappingTable = 'ASLOB'
		Begin
			If isNull(@strEDWCodeValue,'') = '' OR isNull(@strProcedeCodeValue,'') = '' OR isNull(@strProcedeCodeDesc,'') = ''
			Begin
				--Report an Error as we need all of these values to update the Procede Mapping.
				Set @intRetVal = -1
			End
			Else
			Begin
				--As have all the required Values, we can update the Mapping Table Appropriately.
								--First, check if we have this code already in Procede Mapping
				Select @intCheck = Count(*) From Procede.ASLOB Where CodeValue = @strProcedeCodeValue
				
				If @intCheck = 0
				Begin					
					--Add new Cause of Loss to Procede Table
					Insert Into Procede.ASLOB(CodeValue,Description,Active)
						Values
							(@strProcedeCodeValue,@strProcedeCodeDesc,1)
				End
				
				--Update the Mapping of Procede Cause of Loss
				Update Procede.ASLOBMap Set ProcedeASLOBCode=@strProcedeCodeValue,Active=1,UpdateDate=getDate() Where ASLOBCode=@strEDWCodeValue And ProcedeASLOBCode = '###'

				--Return a Success Value.
				Set @intRetVal = 1
			End
		End		
						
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

		Return @intRetVal
		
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

