-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Get_Procede_Codes_Status


CREATE Procedure [SSIS].[usp_Get_Procede_Codes_Status]
	(
		@StatusDate DateTime,
		@strEmailSubject Varchar(250) OUTPUT,
		@strEmailBody Varchar(8000) OUTPUT
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Get_Procede_Codes_Status
* Description: Generates a Email Message in HTML Format to be sent out as alert for Procede Code Mapping
* Input Parameters:	
		@StatusDate 
* Output Parameters: @strEmailSubject, @strEmailBody -- Output Parameters

Execution:
	Exec usp_Get_Procede_Codes_Status <With Appropriate Parameters>

* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 03/15/10	Vikram Bade			1.00			Initial Procedure Development
* 03/16/10	Vikram Bade			1.01			Updated to add the Mapping Tables
* 03/17/10	Vikram Bade			1.02			Changed the formatting of the email.
* 03/24/10	Vikram Bade			1.03			Added Peril Mapping
* 04/01/10	Vikram Bade			1.04			Added Catastrophe Mapping
* 05/04/10	Vikram Bade			1.05			Updated Geography Area to Region
* 05/05/10	Vikram Bade			1.06			Updated Peril to Cause Of Loss
* 02/27/11	Vikram Bade			1.07			Disabled the reporting for Broker as it is not Critical for Procede.
*												Also added the Product Line Hierarchy additions to Procede and Hry Mapping table. 
*												Formatted the stored procedure as per Standards.
* 08/01/12	Vikram Bade			1.06			Added Geographic Area to mapping but Commented it for the moment as there are TOO many and Email will be messed up
* 09/28/12	Vikram Bade			1.07			Added ASLOB
* 10/28/12	Vikram Bade			1.08			Updated the Product Line Hry Select statement.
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
	Declare @useDate DAteTime
	Declare @Min int
	Declare @Max int
	Declare @strHeader Varchar(500)
	Declare @strBody Varchar(8000)
	Declare @strCountTableBody  Varchar(8000)
	Declare @strCountTable Varchar(8000)
	Declare @strCodeTable Varchar(8000)
	Declare @strCodeTableBody  Varchar(8000)
	Declare @RSCountTable Table
	(	
		MapTableID Int identity(1,1),
		MappingTable Varchar(50) NOT NULL,
		NewCodes_Today Varchar(8000) NULL,
		NewCodes_Pending Varchar(8000) NULL,
		Today_DeActivated Varchar(8000) NULL,
		Today_Activated Varchar(8000) NULL,
		AddCount int Default(0) NULL,
		UpdateCount int Default(0) NULL,
		DeleteCount int Default(0) NULL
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
	Declare @strProdHryTableBody  Varchar(8000)
	Declare @strProdLineHryTable Varchar(8000)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

		Set @strCountTable = ''
		Set @strCodeTable = ''
		--Convert the date to mm/dd/yyyy and used in where condition
		Set @useDate = convert(Varchar(10),isnull(@StatusDate,'1/1/1900'),101)


		--Insert all types of mapping tables into table
		Insert Into @RSCountTable(MappingTable) Values('Branch') -- DONE
		--Insert Into @RSCountTable(MappingTable) Values('Broker') -- DONE -- Disabled as this is Not Critical for Procede Mapping
		Insert Into @RSCountTable(MappingTable) Values('Catastrophe')-- DONE
		--Insert Into @RSCountTable(MappingTable) Values('Claimant') -- TBD
		Insert Into @RSCountTable(MappingTable) Values('Country')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Coverage Line')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Coverage Sub Line')-- DONE
		--Insert Into @RSCountTable(MappingTable) Values('Coverage Type') -- No DFT -- TBD
		Insert Into @RSCountTable(MappingTable) Values('Currency')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Region')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Legal Entity') -- No DFT -- DONE
		--Insert Into @RSCountTable(MappingTable) Values('Line Of Business') -- TBD
		--Insert Into @RSCountTable(MappingTable) Values('Participant')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Cause Of Loss (Peril)')-- DONE
		--Insert Into @RSCountTable(MappingTable) Values('Producer') -- TBD
		--Insert Into @RSCountTable(MappingTable) Values('Product') -- TBD
		Insert Into @RSCountTable(MappingTable) Values('Product Line')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Profit Center') -- No DFT -- DONE
		Insert Into @RSCountTable(MappingTable) Values('Risk Type') -- No DFT -- DONE
		Insert Into @RSCountTable(MappingTable) Values('State')-- DONE
		Insert Into @RSCountTable(MappingTable) Values('Transaction Type') -- No DFT -- DONE
		Insert Into @RSCountTable(MappingTable) Values('Treaty Allocation') -- -- DONE

		Insert Into @RSCountTable(MappingTable) Values('Geographic Area') -- -- DONE
		Insert Into @RSCountTable(MappingTable) Values('ASLOB') -- -- DONE

		--1. Get Branch  Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.BranchMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.BranchMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.BranchMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeBranchCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.BranchCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BranchMap PBM
						Inner Join Branch BR 
							on BR.CodeValue = PBM.BranchCode
					Where O.MappingTable = 'Branch'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeBranchCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.BranchCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BranchMap PBM
						Inner Join Branch BR 
							on BR.CodeValue = PBM.BranchCode
					Where O.MappingTable = 'Branch'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)   = @useDate And PBM.Active = 0 And PBM.ProcedeBranchCode != '###' Then PBM.BranchCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BranchMap PBM
						Inner Join Branch BR 
							on BR.CodeValue = PBM.BranchCode
					Where O.MappingTable = 'Branch'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)   = @useDate And PBM.Active = 1 And PBM.ProcedeBranchCode != '###' Then PBM.BranchCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BranchMap PBM
						Inner Join Branch BR 
							on BR.CodeValue = PBM.BranchCode
					Where O.MappingTable = 'Branch'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Branch'

		--2. Get State Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.StateMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.StateMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.StateMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeStateCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.StateCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.StateMap PBM
						Inner Join State BR 
							on BR.CodeValue = PBM.StateCode
					Where O.MappingTable = 'State'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeStateCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.StateCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.StateMap PBM
						Inner Join State BR 
							on BR.CodeValue = PBM.StateCode
					Where O.MappingTable = 'State'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeStateCode != '###' Then PBM.StateCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.StateMap PBM
						Inner Join State BR 
							on BR.CodeValue = PBM.StateCode
					Where O.MappingTable = 'State'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeStateCode != '###' Then PBM.StateCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.StateMap PBM
						Inner Join State BR 
							on BR.CodeValue = PBM.StateCode
					Where O.MappingTable = 'State'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='State'

		--2A. Get Catastrophe Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CatastropheMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CatastropheMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CatastropheMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCatastropheCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CatastropheCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CatastropheMap PBM
						Inner Join Catastrophe BR 
							on BR.CodeValue = PBM.CatastropheCode
					Where O.MappingTable = 'Catastrophe'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCatastropheCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CatastropheCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CatastropheMap PBM
						Inner Join Catastrophe BR 
							on BR.CodeValue = PBM.CatastropheCode
					Where O.MappingTable = 'Catastrophe'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCatastropheCode != '###' Then PBM.CatastropheCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CatastropheMap PBM
						Inner Join Catastrophe BR 
							on BR.CodeValue = PBM.CatastropheCode
					Where O.MappingTable = 'Catastrophe'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCatastropheCode != '###' Then PBM.CatastropheCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CatastropheMap PBM
						Inner Join Catastrophe BR 
							on BR.CodeValue = PBM.CatastropheCode
					Where O.MappingTable = 'Catastrophe'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Catastrophe'

		--3. Get Country Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CountryMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CountryMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CountryMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCountryCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CountryCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CountryMap PBM
						Inner Join Country BR 
							on BR.CodeValue = PBM.CountryCode
					Where O.MappingTable = 'Country'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCountryCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CountryCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CountryMap PBM
						Inner Join Country BR 
							on BR.CodeValue = PBM.CountryCode
					Where O.MappingTable = 'Country'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCountryCode != '###' Then PBM.CountryCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CountryMap PBM
						Inner Join Country BR 
							on BR.CodeValue = PBM.CountryCode
					Where O.MappingTable = 'Country'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCountryCode != '###' Then PBM.CountryCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CountryMap PBM
						Inner Join Country BR 
							on BR.CodeValue = PBM.CountryCode
					Where O.MappingTable = 'Country'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Country'

		--4. Get Region Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.RegionMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.RegionMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.RegionMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeRegionCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.RegionCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RegionMap PBM
						Inner Join Region BR 
							on BR.CodeValue = PBM.RegionCode
					Where O.MappingTable = 'Region'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeRegionCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.RegionCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RegionMap PBM
						Inner Join Region BR 
							on BR.CodeValue = PBM.RegionCode
					Where O.MappingTable = 'Region'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeRegionCode != '###' Then PBM.RegionCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RegionMap PBM
						Inner Join Region BR 
							on BR.CodeValue = PBM.RegionCode
					Where O.MappingTable = 'Region'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeRegionCode != '###' Then PBM.RegionCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RegionMap PBM
						Inner Join Region BR 
							on BR.CodeValue = PBM.RegionCode
					Where O.MappingTable = 'Region'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Region'

		/* -- Disabled on 02/27/2012 as This is not critical for Procede.
		--5. Get Broker Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.BrokerMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.BrokerMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.BrokerMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeBrokerCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.BrokerCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BrokerMap PBM
						Inner Join Broker BR 
							on BR.CodeValue = PBM.BrokerCode
					Where O.MappingTable = 'Broker'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeBrokerCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.BrokerCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BrokerMap PBM
						Inner Join Broker BR 
							on BR.CodeValue = PBM.BrokerCode
					Where O.MappingTable = 'Broker'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeBrokerCode != '###' Then PBM.BrokerCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BrokerMap PBM
						Inner Join Broker BR 
							on BR.CodeValue = PBM.BrokerCode
					Where O.MappingTable = 'Broker'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeBrokerCode != '###' Then PBM.BrokerCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.BrokerMap PBM
						Inner Join Broker BR 
							on BR.CodeValue = PBM.BrokerCode
					Where O.MappingTable = 'Broker'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Broker'
		*/ -- Disabled on 02/27/2012 as This is not critical for Procede.

		--6. Get Coverage Line Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CoverageLineMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CoverageLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CoverageLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCoverageLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CoverageLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageLineMap PBM
						Inner Join CoverageLine BR 
							on BR.CodeValue = PBM.CoverageLineCode
					Where O.MappingTable = 'Coverage Line'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCoverageLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CoverageLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageLineMap PBM
						Inner Join CoverageLine BR 
							on BR.CodeValue = PBM.CoverageLineCode
					Where O.MappingTable = 'Coverage Line'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCoverageLineCode != '###' Then PBM.CoverageLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageLineMap PBM
						Inner Join CoverageLine BR 
							on BR.CodeValue = PBM.CoverageLineCode
					Where O.MappingTable = 'Coverage Line'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCoverageLineCode != '###' Then PBM.CoverageLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageLineMap PBM
						Inner Join CoverageLine BR 
							on BR.CodeValue = PBM.CoverageLineCode
					Where O.MappingTable = 'Coverage Line'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Coverage Line'

		--7. Get Currency Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CurrencyMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CurrencyMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CurrencyMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCurrencyCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CurrencyCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CurrencyMap PBM
						Inner Join Currency BR 
							on BR.CodeValue = PBM.CurrencyCode
					Where O.MappingTable = 'Currency'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCurrencyCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CurrencyCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CurrencyMap PBM
						Inner Join Currency BR 
							on BR.CodeValue = PBM.CurrencyCode
					Where O.MappingTable = 'Currency'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCurrencyCode != '###' Then PBM.CurrencyCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CurrencyMap PBM
						Inner Join Currency BR 
							on BR.CodeValue = PBM.CurrencyCode
					Where O.MappingTable = 'Currency'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCurrencyCode != '###' Then PBM.CurrencyCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CurrencyMap PBM
						Inner Join Currency BR 
							on BR.CodeValue = PBM.CurrencyCode
					Where O.MappingTable = 'Currency'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Currency'

		--8. Get Coverage Sub Line Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CoverageSubLineMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CoverageSubLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CoverageSubLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCoverageSubLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CoverageSubLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageSubLineMap PBM
						Inner Join CoverageSubLine BR 
							on BR.CodeValue = PBM.CoverageSubLineCode
					Where O.MappingTable = 'Coverage Sub Line'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCoverageSubLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CoverageSubLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageSubLineMap PBM
						Inner Join CoverageSubLine BR 
							on BR.CodeValue = PBM.CoverageSubLineCode
					Where O.MappingTable = 'Coverage Sub Line'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCoverageSubLineCode != '###' Then PBM.CoverageSubLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageSubLineMap PBM
						Inner Join CoverageSubLine BR 
							on BR.CodeValue = PBM.CoverageSubLineCode
					Where O.MappingTable = 'Coverage Sub Line'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCoverageSubLineCode != '###' Then PBM.CoverageSubLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CoverageSubLineMap PBM
						Inner Join CoverageSubLine BR 
							on BR.CodeValue = PBM.CoverageSubLineCode
					Where O.MappingTable = 'Coverage Sub Line'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Coverage Sub Line'

		--9. Get Participant Statistics
		/*
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.ParticipantMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.ParticipantMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.ParticipantMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeParticipantCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.ParticipantCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ParticipantMap PBM
						Inner Join Participant BR 
							on BR.CodeValue = PBM.ParticipantCode
					Where O.MappingTable = 'Participant'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeParticipantCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.ParticipantCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ParticipantMap PBM
						Inner Join Participant BR 
							on BR.CodeValue = PBM.ParticipantCode
					Where O.MappingTable = 'Participant'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeParticipantCode != '###' Then PBM.ParticipantCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ParticipantMap PBM
						Inner Join Participant BR 
							on BR.CodeValue = PBM.ParticipantCode
					Where O.MappingTable = 'Participant'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeParticipantCode != '###' Then PBM.ParticipantCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ParticipantMap PBM
						Inner Join Participant BR 
							on BR.CodeValue = PBM.ParticipantCode
					Where O.MappingTable = 'Participant'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Participant'
		*/
		--9a. Get Cause Of Loss (Peril) Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.CauseOfLossMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.CauseOfLossMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.CauseOfLossMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCauseOfLossCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.CauseOfLossCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CauseOfLossMap PBM
						Inner Join CauseOfLoss BR 
							on BR.CodeValue = PBM.CauseOfLossCode
					Where O.MappingTable = 'Cause Of Loss (Peril)'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeCauseOfLossCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.CauseOfLossCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CauseOfLossMap PBM
						Inner Join CauseOfLoss BR 
							on BR.CodeValue = PBM.CauseOfLossCode
					Where O.MappingTable = 'Cause Of Loss (Peril)'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeCauseOfLossCode != '###' Then PBM.CauseOfLossCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CauseOfLossMap PBM
						Inner Join CauseOfLoss BR 
							on BR.CodeValue = PBM.CauseOfLossCode
					Where O.MappingTable = 'Cause Of Loss (Peril)'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeCauseOfLossCode != '###' Then PBM.CauseOfLossCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.CauseOfLossMap PBM
						Inner Join CauseOfLoss BR 
							on BR.CodeValue = PBM.CauseOfLossCode
					Where O.MappingTable = 'Cause Of Loss (Peril)'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Cause Of Loss (Peril)'

		--10. Get Product Line Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.ProductLineMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.ProductLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.ProductLineMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeProductLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.ProductLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProductLineMap PBM
						Inner Join ProductLine BR 
							on BR.CodeValue = PBM.ProductLineCode
					Where O.MappingTable = 'Product Line'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeProductLineCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.ProductLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProductLineMap PBM
						Inner Join ProductLine BR 
							on BR.CodeValue = PBM.ProductLineCode
					Where O.MappingTable = 'Product Line'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeProductLineCode != '###' Then PBM.ProductLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProductLineMap PBM
						Inner Join ProductLine BR 
							on BR.CodeValue = PBM.ProductLineCode
					Where O.MappingTable = 'Product Line'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeProductLineCode != '###' Then PBM.ProductLineCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProductLineMap PBM
						Inner Join ProductLine BR 
							on BR.CodeValue = PBM.ProductLineCode
					Where O.MappingTable = 'Product Line'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Product Line'

		--11. Get Risk Type Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.RiskTypeMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.RiskTypeMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.RiskTypeMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeRiskTypeCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.RiskTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RiskTypeMap PBM
						Inner Join RiskType BR 
							on BR.CodeValue = PBM.RiskTypeCode
					Where O.MappingTable = 'Risk Type'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeRiskTypeCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.RiskTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RiskTypeMap PBM
						Inner Join RiskType BR 
							on BR.CodeValue = PBM.RiskTypeCode
					Where O.MappingTable = 'Risk Type'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeRiskTypeCode != '###' Then PBM.RiskTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RiskTypeMap PBM
						Inner Join RiskType BR 
							on BR.CodeValue = PBM.RiskTypeCode
					Where O.MappingTable = 'Risk Type'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeRiskTypeCode != '###' Then PBM.RiskTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.RiskTypeMap PBM
						Inner Join RiskType BR 
							on BR.CodeValue = PBM.RiskTypeCode
					Where O.MappingTable = 'Risk Type'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Risk Type'

		--12. Get Profit Center Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.ProfitCenterMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.ProfitCenterMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.ProfitCenterMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeProfitCenterCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.ProfitCenterCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProfitCenterMap PBM
						Inner Join ProfitCenter BR 
							on BR.CodeValue = PBM.ProfitCenterCode
					Where O.MappingTable = 'Profit Center'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeProfitCenterCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.ProfitCenterCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProfitCenterMap PBM
						Inner Join ProfitCenter BR 
							on BR.CodeValue = PBM.ProfitCenterCode
					Where O.MappingTable = 'Profit Center'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeProfitCenterCode != '###' Then PBM.ProfitCenterCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProfitCenterMap PBM
						Inner Join ProfitCenter BR 
							on BR.CodeValue = PBM.ProfitCenterCode
					Where O.MappingTable = 'Profit Center'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeProfitCenterCode != '###' Then PBM.ProfitCenterCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ProfitCenterMap PBM
						Inner Join ProfitCenter BR 
							on BR.CodeValue = PBM.ProfitCenterCode
					Where O.MappingTable = 'Profit Center'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Profit Center'

		--13. Get Transaction Type Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.TransactionTypeMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.TransactionTypeMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.TransactionTypeMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeTransactionTypeCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.TransactionTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.TransactionTypeMap PBM
						Inner Join TransactionType BR 
							on BR.CodeValue = PBM.TransactionTypeCode
					Where O.MappingTable = 'Transaction Type'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeTransactionTypeCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.TransactionTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.TransactionTypeMap PBM
						Inner Join TransactionType BR 
							on BR.CodeValue = PBM.TransactionTypeCode
					Where O.MappingTable = 'Transaction Type'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeTransactionTypeCode != '###' Then PBM.TransactionTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.TransactionTypeMap PBM
						Inner Join TransactionType BR 
							on BR.CodeValue = PBM.TransactionTypeCode
					Where O.MappingTable = 'Transaction Type'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeTransactionTypeCode != '###' Then PBM.TransactionTypeCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.TransactionTypeMap PBM
						Inner Join TransactionType BR 
							on BR.CodeValue = PBM.TransactionTypeCode
					Where O.MappingTable = 'Transaction Type'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Transaction Type'

		--14. Get Legal Entity Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.LegalEntityMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.LegalEntityMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.LegalEntityMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeLegalEntityCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.LegalEntityCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.LegalEntityMap PBM
						Inner Join LegalEntity BR 
							on BR.CodeValue = PBM.LegalEntityCode
					Where O.MappingTable = 'Legal Entity'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeLegalEntityCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.LegalEntityCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.LegalEntityMap PBM
						Inner Join LegalEntity BR 
							on BR.CodeValue = PBM.LegalEntityCode
					Where O.MappingTable = 'Legal Entity'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeLegalEntityCode != '###' Then PBM.LegalEntityCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.LegalEntityMap PBM
						Inner Join LegalEntity BR 
							on BR.CodeValue = PBM.LegalEntityCode
					Where O.MappingTable = 'Legal Entity'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeLegalEntityCode != '###' Then PBM.LegalEntityCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.LegalEntityMap PBM
						Inner Join LegalEntity BR 
							on BR.CodeValue = PBM.LegalEntityCode
					Where O.MappingTable = 'Legal Entity'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Legal Entity'

		--15. Get EDWTreatyAllocationDescription Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.TreatyAllocationMatrixMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.TreatyAllocationMatrixMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.TreatyAllocationMatrixMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeTreatyAllocationCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.EDWTreatyAllocationDescription
					End as [text()] 
					From Procede.TreatyAllocationMatrixMap PBM
					Where O.MappingTable = 'Treaty Allocation'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeTreatyAllocationCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.EDWTreatyAllocationDescription
					End as [text()] 
					From Procede.TreatyAllocationMatrixMap PBM
					Where O.MappingTable = 'Treaty Allocation'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)   = @useDate And PBM.Active = 0 And PBM.ProcedeTreatyAllocationCode != '###' Then PBM.EDWTreatyAllocationDescription
					End as [text()] 
					From Procede.TreatyAllocationMatrixMap PBM
					Where O.MappingTable = 'Treaty Allocation'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)   = @useDate And PBM.Active = 1 And PBM.ProcedeTreatyAllocationCode != '###' Then PBM.EDWTreatyAllocationDescription
					End as [text()] 
					From Procede.TreatyAllocationMatrixMap PBM
					Where O.MappingTable = 'Treaty Allocation'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Treaty Allocation'

--2. Get Geographi Area Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.GeographicAreaMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.GeographicAreaMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.GeographicAreaMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeGeographicAreaCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.GeographicAreaCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.GeographicAreaMap PBM
						Inner Join GeographicArea BR 
							on BR.CodeValue = PBM.GeographicAreaCode
					Where O.MappingTable = 'Geographic Area'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeGeographicAreaCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.GeographicAreaCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.GeographicAreaMap PBM
						Inner Join GeographicArea BR 
							on BR.CodeValue = PBM.GeographicAreaCode
					Where O.MappingTable = 'Geographic Area'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeGeographicAreaCode != '###' Then PBM.GeographicAreaCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.GeographicAreaMap PBM
						Inner Join GeographicArea BR 
							on BR.CodeValue = PBM.GeographicAreaCode
					Where O.MappingTable = 'Geographic Area'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeGeographicAreaCode != '###' Then PBM.GeographicAreaCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.GeographicAreaMap PBM
						Inner Join GeographicArea BR 
							on BR.CodeValue = PBM.GeographicAreaCode
					Where O.MappingTable = 'Geographic Area'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='Geographic Area'


--2. Get ASLOB Statistics
		Update @RSCountTable	
		Set 
			NewCodes_Today = SubQ.NewCodes_Today
			,NewCodes_Pending = SubQ.NewCodes_Pending
			,Today_DeActivated =SubQ.Today_DeActivated
			,Today_Activated = SubQ.Today_Activated
			,AddCount = (Select 
						count(*) 
					From Procede.ASLOBMap
					Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
			,UpdateCount = (Select 
						count(*) 
					From Procede.ASLOBMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 1)
			,DeleteCount = (Select 
						count(*)
					From Procede.ASLOBMap
					Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
					And Active = 0)
		From @RSCountTable RCT
		Inner Join
		(
				SELECT o.MappingTable
					,substring(D.alist,2,8000) As NewCodes_Today
					,substring(D1.alist,2,8000) As NewCodes_Pending
					,substring(D2.alist,2,8000) As Today_DeActivated
					,substring(D3.alist,2,8000) As Today_Activated
				from
				(SELECT MappingTable FROM @RSCountTable GROUP BY MappingTable
				 ) O
				 CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeASLOBCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = @useDate Then PBM.ASLOBCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ASLOBMap PBM
						Inner Join ASLOB BR 
							on BR.CodeValue = PBM.ASLOBCode
					Where O.MappingTable = 'ASLOB'
					for xml path('')
				) D(alist)
				CROSS APPLY
				(Select
					'~' + Case
						When PBM.ProcedeASLOBCode = '###' And  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  != @useDate Then PBM.ASLOBCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ASLOBMap PBM
						Inner Join ASLOB BR 
							on BR.CodeValue = PBM.ASLOBCode
					Where O.MappingTable = 'ASLOB'
					for xml path('')
				) D1(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 0 And PBM.ProcedeASLOBCode != '###' Then PBM.ASLOBCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ASLOBMap PBM
						Inner Join ASLOB BR 
							on BR.CodeValue = PBM.ASLOBCode
					Where O.MappingTable = 'ASLOB'
					for xml path('')
				) D2(alist)
				CROSS APPLY
				(Select
					'~' + Case	
						When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = @useDate And PBM.Active = 1 And PBM.ProcedeASLOBCode != '###' Then PBM.ASLOBCode + ' - ' + BR.Description
					End as [text()] 
					From Procede.ASLOBMap PBM
						Inner Join ASLOB BR 
							on BR.CodeValue = PBM.ASLOBCode
					Where O.MappingTable = 'ASLOB'
					for xml path('')
				) D3(alist)			
		) SubQ			
		on RCT.MappingTable = SubQ.MappingTable		
		Where RCT.MappingTable ='ASLOB'

		--Pick the missing Product Line Hry from dbo table.
		Insert Into @PrdHryTable
		(
			EDWProductLine,
			ProcedeProductLine,
			EDWCoverageLine,
			ProcedeCoverageLine,
			EDWCoverageSubLine,
			ProcedeCoverageSubLineCode,
			EntryDate
		)
		Select
			PLH.ProductLineCodeValue EDWProductLine
			,PPLM.ProcedeProductLineCode ProcedeProductLine
			,PLH.CoverageLineCodeValue EDWCoverageLine
			,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
			,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
			,isNull(PCSLM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLineCode
			,PLH.EntryDate
			From ProductLineHierarchy PLH
				 Left Outer Join Procede.ProductLineMap  PPLM on PPLM.ProductLineCode = PLH.ProductLineCodeValue
				 Left Outer Join Procede.CoverageLineMap  PCLM on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
				 Left Outer Join Procede.CoverageSubLineMap  PCSLM on PCSLM.CoverageSubLineCode = PLH.CoverageSubLineCodeValue
			Where 
			PLH.Active = 1
			And (PPLM.ProcedeProductLineCode = '###' OR PCLM.ProcedeCoverageLineCode = '###' OR isNull(PCSLM.ProcedeCoverageSubLineCode,'') = '###')
		UNION
		Select
			PLH.ProductLineCodeValue EDWProductLine
			,PPLM.ProcedeProductLineCode ProcedeProductLine
			,PLH.CoverageLineCodeValue EDWCoverageLine
			,PCLM.ProcedeCoverageLineCode ProcedeCoverageLine
			,PLH.CoverageSubLineCodeValue EDWCoverageSubLine
			,isNull(PCSLM.ProcedeCoverageSubLineCode,'') ProcedeCoverageSubLineCode
			,PLH.EntryDate
			From ProductLineHierarchy PLH
				 Left Outer Join Procede.ProductLineMap  PPLM on PPLM.ProductLineCode = PLH.ProductLineCodeValue
				 Left Outer Join Procede.CoverageLineMap  PCLM on PCLM.CoverageLineCode = PLH.CoverageLineCodeValue
				 Left Outer Join Procede.CoverageSubLineMap  PCSLM on PCSLM.CoverageSubLineCode = PLH.CoverageSubLineCodeValue
				 Left Outer Join Procede.ProductLineHierarchy PPLH on
					PPLH.ProductLineCodeValue = PPLM.ProcedeProductLineCode And PPLH.CoverageLineCodeValue = PCLM.ProcedeCoverageLineCode
			Where 
			PLH.Active = 1
			And 
			(
					(PPLM.ProcedeProductLineCode != '###' OR PCLM.ProcedeCoverageLineCode != '###' OR isNull(PCSLM.ProcedeCoverageSubLineCode,'') != '###')
			)
			And PPLH.ProductLineCodeValue is NULL

		--Loop  Through the Table and generate a String of HTML for Product Line HRY.
		select @Min = min(ProdHryID) from @PrdHryTable
		select @Max = max(ProdHryID) from @PrdHryTable

		Set @strProdLineHryTable  = '<BR><B>The below is the Product Line Hierarchy updates which need to be made in Procede and Product Line Hierarchy mapping table.<B><BR><BR><Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>EDW Product Line</b></TD><TD><b>Procede Product Line</b></TD><TD><b>EDW Coverage Line</b></TD>'
		Set @strProdLineHryTable  = @strProdLineHryTable + '<TD><b>Procede Coverage Line</b></TD><TD><b>EDW Coverage SubLine</b></TD><TD><b>Procede Coverage SubLine Code</b></TD></TR>'

		Set @strProdHryTableBody = ''

		--Generate HTML Message Body
		while @Min <= @Max begin
			Select 
				@strProdHryTableBody = 
				Case
					When Len(ProdHryID) > 0 Then
						@strProdHryTableBody  + '<TR><TD>' 
						+ Convert(Varchar(8000),EDWProductLine) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),isNull(ProcedeProductLine,'')) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),isNull(EDWCoverageLine,'')) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),isNull(ProcedeCoverageLine,'')) + '&nbsp;</TD><TD Align=Left>'
						+ Convert(Varchar(8000),isNull(EDWCoverageSubLine,'')) + '&nbsp;</TD><TD Align=Left>'
						+ Convert(Varchar(8000),isNull(ProcedeCoverageSubLineCode,'')) + '&nbsp;</TD></TR>'
					Else
						@strProdHryTableBody
					End
			From @PrdHryTable where ProdHryID = @Min

			--Increment the Count
			set @Min = @Min + 1
		end

		If @strProdHryTableBody != ''
			Begin
				--Close the HTML Table in the Body
				Set @strProdLineHryTable = @strProdLineHryTable + @strProdHryTableBody  + '</Table><BR>'
			End
		Else
			Begin
				--Join Header and Body
				Set @strProdLineHryTable = '<B>There were no new Product Line Hry updates on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + '</B><BR><BR>'
			End


		--Loop  Through the Table and generate a String of HTML
		select @Min = min(MapTableID) from @RSCountTable
		select @Max = max(MapTableID) from @RSCountTable

		--Generate HTML Message Header
		Set @strHeader = '<HTML style="font-family:verdana;font-size:80%">The below is the status of the Procede Mapping Tables as of <B>' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME + '</B><BR><BR>'
		Set @strCountTable  = '<Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>Mapping Table</b></TD><TD><b>Add Count</b></TD><TD><b>Update Count</b></TD><TD><b>Delete Count</b></TD></TR>'
		Set @strCodeTable   = 'The Below is the Status of Procede Codes as of <B>' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + '</B><Br><BR><Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>Mapping Table</b></TD><TD><b>Todays New Codes</b></TD><TD><b>Pending New Codes</b></TD><TD><b>DeActivated Codes</b></TD><TD><b>Activated Codes</b></TD></TR>'

		Set @strCountTableBody = ''
		Set @strCodeTableBody = ''

		--Generate HTML Message Body
		while @Min <= @Max begin
			Select 
				@strCountTableBody  = 
				Case
					When isNull(AddCount,0) > 0 OR isNull(UpdateCount,0) > 0 OR isNull(DeleteCount,0) > 0 Then
						@strCountTableBody  + '<TR><TD>' 
						+ MappingTable + '</TD><TD Align=Center>' 
						+ Convert(Varchar(10),AddCount) + '</TD><TD Align=Center>' 
						+ Convert(Varchar(10),UpdateCount) + '</TD><TD Align=Center>' 
						+ Convert(Varchar(10),DeleteCount) + '</TD></TR>'
					Else
						@strCountTableBody
					End
				,@strCodeTableBody = 
				Case
					When (Len(NewCodes_Today) > 0 OR Len(NewCodes_Pending) > 0 OR Len(Today_DeActivated) > 0 OR Len(Today_Activated) > 0) AND MappingTable != 'Geographic Area' Then
						@strCodeTableBody  + '<TR><TD>' 
						+ MappingTable + '</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),NewCodes_Today) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),NewCodes_Pending) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),Today_DeActivated) + '&nbsp;</TD><TD Align=Left>' 
						+ Convert(Varchar(8000),Today_Activated) + '&nbsp;</TD></TR>'
					Else
						@strCodeTableBody
					End
			From @RSCountTable where MapTableID = @Min

			--Increment the Count
			set @Min = @Min + 1
		end

		If @strCountTableBody != ''
			Begin
				--Close the HTML Table in the Body
				Set @strCountTable = @strCountTable + @strCountTableBody  + '</Table><BR>'
			End
		Else
			Begin
				--Join Header and Body
				Set @strCountTable = 'There were no updates to any Code Tables on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + '<BR><BR>'
			End


		If @strCodeTableBody != ''
			Begin
				--Close the HTML Table in the Body
				Set @strCodeTable = @strCodeTable  + Replace(@strCodeTableBody,'~','<BR>')  + '</Table><BR><BR>'
				Set @strCodeTable = @strCodeTable  + '<b>Notes:</b><BR><b>1. Todays New Codes:</b> New Codes added in EDW and need Appropriate Procede Codes.<Br>'
				Set @strCodeTable = @strCodeTable  + '<b>2. Pending New Codes:</b> Codes added in EDW earlier and have not been mapped to Procede Code yet.<Br>'
				Set @strCodeTable = @strCodeTable  + '<b>3. DeActivated Codes:</b> Codes no longer in EDW and have been set Active = 0 in Procede Mapping.<Br>'
				Set @strCodeTable = @strCodeTable  + '<b>4. Activated Codes:</b> Codes in EDW which were earlier UnActive have now been made active and and have been set Active = 1 in Procede Mapping.<Br>'
			End
		Else
			Begin
				--Join Header and Body
				Set @strCodeTable  = 'There were no changes to any Code Tables on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-')  + ' : ' + @@SERVERNAME
			End

		If @strProdLineHryTable != ''
		Begin
			Set @strCodeTable = @strCodeTable + '<BR>' + @strProdLineHryTable
		End

		--Generate HTML Message Subject
		Set @strEmailSubject = 'Procede Mapping Table Status as of ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME
		Set @strEmailBody = @strHeader + @strCountTable + '<BR>' + @strCodeTable + '</HTML>'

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
