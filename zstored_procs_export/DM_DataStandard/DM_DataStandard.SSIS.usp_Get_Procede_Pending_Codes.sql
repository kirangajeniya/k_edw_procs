-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Get_Procede_Pending_Codes


CREATE Procedure [SSIS].[usp_Get_Procede_Pending_Codes]
	(
		@strMappingTableName Varchar(50)
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Get_Procede_Pending_Codes
* Description: Generates a result set to use which shows Pending codes based on the Code Table Selected
* Input Parameters:	
		@strMappingTableName 
* Output Parameters: Resultset

Execution:
	Exec usp_Get_Procede_Pending_Codes <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/09/12	Vikram Bade			1.00			Initial Procedure Development
* 06/14/12	Vikram Bade			1.08			Update the Profit Center mapping to use dbo.Branch.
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
	Declare @RSCountTable Table
	(	
		MappingTable Varchar(50) NOT NULL,
		PendingCodeValue Varchar(50) NULL,
		PendingCodeDescription Varchar(255) NULL
	);
	Declare @PrdHryTable Table
	(	
		ProdHryID Int identity(1,1),
		EDWProductLine Varchar(50) NOT NULL,
		ProcedeProductLine Varchar(6) NULL,
		EDWCoverageLine Varchar(50) NULL,
		ProcedeCoverageLine Varchar(6) NULL,
		EDWCoverageSubLine Varchar(50) NULL,
		ProcedeCoverageSubLineCode Varchar(6) NULL,
		EntryDate DateTime NULL
	);	

	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

			If @strMappingTableName = 'Branch'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Branch',BR.CodeValue,BR.Description From Procede.BranchMap PBM
															Inner Join Branch BR on BR.CodeValue = PBM.BranchCode
														Where PBM.ProcedeBranchCode  = '###'			
					
				End
				
			If @strMappingTableName = 'Catastrophe'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Catastrophe',BR.CodeValue,BR.Description From Procede.CatastropheMap PBM
															Inner Join Catastrophe BR on BR.CodeValue = PBM.CatastropheCode
														Where PBM.ProcedeCatastropheCode  = '###'			
					
				End	
								
			If @strMappingTableName = 'Country'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Country',BR.CodeValue,BR.Description From Procede.CountryMap PBM
															Inner Join Country BR on BR.CodeValue = PBM.CountryCode
														Where PBM.ProcedeCountryCode  = '###'			
					
				End	
				
			If @strMappingTableName = 'Coverage Line'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Coverage Line',BR.CodeValue,BR.Description From Procede.CoverageLineMap PBM
															Inner Join CoverageLine BR on BR.CodeValue = PBM.CoverageLineCode
														Where PBM.ProcedeCoverageLineCode  = '###'			
					
				End	
								
			If @strMappingTableName = 'Coverage Sub Line'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Coverage Sub Line',BR.CodeValue,BR.Description From Procede.CoverageSubLineMap PBM
															Inner Join CoverageSubLine BR on BR.CodeValue = PBM.CoverageSubLineCode
														Where PBM.ProcedeCoverageSubLineCode  = '###'			
					
				End	
				
			If @strMappingTableName = 'Currency'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Currency',BR.CodeValue,BR.Description From Procede.CurrencyMap PBM
															Inner Join Currency BR on BR.CodeValue = PBM.CurrencyCode
														Where PBM.ProcedeCurrencyCode  = '###'			
					
				End	
								
			If @strMappingTableName = 'Region'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Region',BR.CodeValue,BR.Description From Procede.RegionMap PBM
															Inner Join Region BR on BR.CodeValue = PBM.RegionCode
														Where PBM.ProcedeRegionCode  = '###'			
					
				End	
					
			If @strMappingTableName = 'Legal Entity'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Legal Entity',BR.CodeValue,BR.Description From Procede.LegalEntityMap PBM
															Inner Join LegalEntity BR on BR.CodeValue = PBM.LegalEntityCode
														Where PBM.ProcedeLegalEntityCode  = '###'			
					
				End	
																								
			If @strMappingTableName = 'Cause Of Loss'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Cause Of Loss',BR.CodeValue,BR.Description From Procede.CauseOfLossMap PBM
															Inner Join CauseOfLoss BR on BR.CodeValue = PBM.CauseOfLossCode
														Where PBM.ProcedeCauseOfLossCode  = '###'			
					
				End
				
			If @strMappingTableName = 'Product Line'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Product Line',BR.CodeValue,BR.Description From Procede.ProductLineMap PBM
															Inner Join ProductLine BR on BR.CodeValue = PBM.ProductLineCode
														Where PBM.ProcedeProductLineCode  = '###'			
					
				End				

			
			If @strMappingTableName = 'Profit Center'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Profit Center',BR.CodeValue,BR.Description From Procede.ProfitCenterMap PBM
															Inner Join Branch BR on BR.CodeValue = PBM.ProfitCenterCode
														Where PBM.ProcedeProfitCenterCode  = '###'			
					
				End
				
			If @strMappingTableName = 'Risk Type'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Risk Type',BR.CodeValue,BR.Description From Procede.RiskTypeMap PBM
															Inner Join RiskType BR on BR.CodeValue = PBM.RiskTypeCode
														Where PBM.ProcedeRiskTypeCode  = '###'			
					
				End
								
			If @strMappingTableName = 'State'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'State',BR.CodeValue,BR.Description From Procede.StateMap PBM
															Inner Join State BR on BR.CodeValue = PBM.StateCode
														Where PBM.ProcedeStateCode  = '###'			
					
				End	
				
			If @strMappingTableName = 'Transaction Type'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Transaction Type',BR.CodeValue,BR.Description From Procede.TransactionTypeMap PBM
															Inner Join TransactionType BR on BR.CodeValue = PBM.TransactionTypeCode
														Where PBM.ProcedeTransactionTypeCode  = '###'			
					
				End							
						
			If @strMappingTableName = 'Geographic Area'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'Geographic Area',BR.CodeValue,BR.Description From Procede.GeographicAreaMap PBM
															Inner Join dbo.GeographicArea BR on BR.CodeValue = PBM.GeographicAreaCode
														Where PBM.ProcedeGeographicAreaCode  = '###'			
					
				End	
				
			If @strMappingTableName = 'ASLOB'
				Begin
					Insert Into @RSCountTable(MappingTable,PendingCodeValue,PendingCodeDescription)
						Select 'ASLOB',BR.CodeValue,BR.Description From Procede.ASLOBMap PBM
															Inner Join dbo.ASLOB BR on BR.CodeValue = PBM.ASLOBCode
														Where PBM.ProcedeASLOBCode  = '###'			
					
				End						
															
			--Finally, return the resultset
			Select * From @RSCountTable Order by PendingCodeValue
		
		 
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		--EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
  --         @pn_rows_processed = @vn_rows_processed,
  --         @pdt_data_datetime = @vdt_data_datetime,
  --         @pdt_process_start_datetime = @vdt_process_start_datetime,
  --         @pdt_process_end_datetime = @vdt_process_end_datetime,
  --         @pn_error_number = @vn_error, @ps_comment = NULL,
  --         @pn_max_processed_event_id = @vn_max_event_id						
						
       

    END TRY
    
BEGIN CATCH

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

