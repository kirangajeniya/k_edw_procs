-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Get_EDW_Codes_Status

CREATE Procedure [SSIS].[usp_Get_EDW_Codes_Status]
	(
		@StatusDate DateTime,
		@strEmailSubject Varchar(250) OUTPUT,
		@strEmailBody Varchar(8000) OUTPUT
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: SSIS.usp_Get_EDW_Codes_Status
* Description: Generates a Email Message in HTML Format to be sent out as alert
* Input Parameters:	
		@StatusDate 
* Output Parameters: @strEmailSubject, @strEmailBody -- Output Parameters

Execution:
	Exec SSIS.usp_Get_EDW_Codes_Status <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 02/24/10	Vikram Bade			1.00			Initial Procedure Development
* 02/26/10	Vikram Bade			1.01			Updates made to message data and also added additional code tables
* 03/03/10	Vikram Bade			1.02			Added Coverage Line and Coverage Sub Line
* 03/10/10	Vikram Bade			1.03			Added Geographic Area
* 03/11/10	Vikram Bade			1.04			Added Broker
* 03/16/10	Vikram Bade			1.04			Changed the Email Body variables to Varchar(8000)
* 03/24/10	Vikram Bade			1.05			Added Peril
* 03/26/10	Vikram Bade			1.06			Added Product Line Hierarchy in Alert Email
* 04/01/10	Vikram Bade			1.07			Added Catastrophe in Alert Email
* 05/04/10	Vikram Bade			1.08			Changed the GeographicArea Table to Region
* 05/05/10	Vikram Bade			1.09			Changed the Peril Table to CauseOfLoss
* 07/28/10	Vikram Bade			1.10			Added Contract, Contract Layer in Alert Email
* 08/01/12	Vikram Bade			1.20			Added Geographic Area
* 09/28/12	Vikram Bade			1.30			Added ASLOB
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
--Disable Row Counts
Set NoCount ON

--Declare Variables
Declare @useDate DAteTime
Declare @Min int
Declare @Max int
Declare @strHeader Varchar(500)
Declare @strBody Varchar(8000)
Declare @strTableBody Varchar(8000)

Set @strBody = ''

Declare @RSCountTable Table
(	
	MapTableID Int identity(1,1),
	MappingTable Varchar(50) NOT NULL,
    AddCount int Default(0) NULL,
    UpdateCount int Default(0) NULL,
    DeleteCount int Default(0) NULL
);

--Convert the date to mm/dd/yyyy and used in where condition
Set @useDate = convert(Varchar(10),isnull(@StatusDate,'1/1/1900'),101)


--Insert all types of mapping tables into table
Insert Into @RSCountTable(MappingTable) Values('Branch')
Insert Into @RSCountTable(MappingTable) Values('Broker') 
Insert Into @RSCountTable(MappingTable) Values('Catastrophe') 
Insert Into @RSCountTable(MappingTable) Values('Claimant') 
Insert Into @RSCountTable(MappingTable) Values('Country')
Insert Into @RSCountTable(MappingTable) Values('Coverage Line')
Insert Into @RSCountTable(MappingTable) Values('Coverage Sub Line')
Insert Into @RSCountTable(MappingTable) Values('Coverage Type') -- No DFT
Insert Into @RSCountTable(MappingTable) Values('Currency')
Insert Into @RSCountTable(MappingTable) Values('Region')
Insert Into @RSCountTable(MappingTable) Values('Insured')
Insert Into @RSCountTable(MappingTable) Values('Legal Entity') 
Insert Into @RSCountTable(MappingTable) Values('Line Of Business')
Insert Into @RSCountTable(MappingTable) Values('Participant')
Insert Into @RSCountTable(MappingTable) Values('Cause Of Loss')
Insert Into @RSCountTable(MappingTable) Values('Producer')
Insert Into @RSCountTable(MappingTable) Values('Product')
Insert Into @RSCountTable(MappingTable) Values('Product Line')
Insert Into @RSCountTable(MappingTable) Values('Product Line Hierarchy')
Insert Into @RSCountTable(MappingTable) Values('Profit Center') -- No DFT
Insert Into @RSCountTable(MappingTable) Values('PUC')
Insert Into @RSCountTable(MappingTable) Values('Risk Type') -- No DFT
Insert Into @RSCountTable(MappingTable) Values('State')
Insert Into @RSCountTable(MappingTable) Values('Transaction Type') 
Insert Into @RSCountTable(MappingTable) Values('Underwriter')

Insert Into @RSCountTable(MappingTable) Values('Contract')
Insert Into @RSCountTable(MappingTable) Values('Contract Layer')

Insert Into @RSCountTable(MappingTable) Values('Geographic Area')
Insert Into @RSCountTable(MappingTable) Values('ASLOB')

--Update the table for Added, Updated and Deleted Counts for Branch
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Branch
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Branch
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Branch
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Branch'
	
--Update the table for Added, Updated and Deleted Counts for Broker
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Broker
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Broker
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Broker
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Broker'
		
--Update the table for Added, Updated and Deleted Counts for Catastrophe
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Catastrophe
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Catastrophe
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Catastrophe
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Catastrophe'
			
--Update the table for Added, Updated and Deleted Counts for Claimant
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Claimant
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Claimant
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Claimant
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Claimant'

--Update the table for Added, Updated and Deleted Counts for Country	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Country
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Country
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Country
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Country'

--Update the table for Added, Updated and Deleted Counts for Coverage Line	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From CoverageLine
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From CoverageLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From CoverageLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Coverage Line'
	
	--Update the table for Added, Updated and Deleted Counts for Coverage Sub Line	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From CoverageSubLine
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From CoverageSubLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From CoverageSubLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Coverage Sub Line'	
	
--Update the table for Added, Updated and Deleted Counts for CoverageType	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From CoverageType
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From CoverageType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From CoverageType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Coverage Type'

--Update the table for Added, Updated and Deleted Counts for Currency	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Currency
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Currency
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Currency
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Currency'
			
--Update the table for Added, Updated and Deleted Counts for Region
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Region
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Region
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Region
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Region'
							
--Update the table for Added, Updated and Deleted Counts for Insured	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Insured
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Insured
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Insured
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Insured'

--Update the table for Added, Updated and Deleted Counts for Legal Entity	
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From LegalEntity
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From LegalEntity
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From LegalEntity
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Legal Entity'
						
												
--Update the table for Added, Updated and Deleted Counts for LineOfBusiness
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From LineOfBusiness
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From LineOfBusiness
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From LineOfBusiness
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Line Of Business'
		
--Update the table for Added, Updated and Deleted Counts for Participant
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Participant
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Participant
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Participant
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Participant'
	
--Update the table for Added, Updated and Deleted Counts for Cause Of Loss
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From CauseOfLoss
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From CauseOfLoss
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From CauseOfLoss
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Cause Of Loss'
		
--Update the table for Added, Updated and Deleted Counts for Producer
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Producer
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Producer
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Producer
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Producer'
	
--Update the table for Added, Updated and Deleted Counts for Product
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Product
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Product
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Product
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Product'
				
--Update the table for Added, Updated and Deleted Counts for Product Line
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From ProductLine
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From ProductLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From ProductLine
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Product Line'
	
--Update the table for Added, Updated and Deleted Counts for 'Product Line Hierarchy'
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From ProductLineHierarchy
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From ProductLineHierarchy
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From ProductLineHierarchy
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Product Line Hierarchy'
	
	
--Update the table for Added, Updated and Deleted Counts for Profit Center
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From ProfitCenter
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From ProfitCenter
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From ProfitCenter
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Profit Center'
	
--Update the table for Added, Updated and Deleted Counts for PUC
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From PUC
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From PUC
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From PUC
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'PUC'
	
--Update the table for Added, Updated and Deleted Counts for Risk Type
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From RiskType
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From RiskType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From RiskType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Risk Type'
									
--Update the table for Added, Updated and Deleted Counts for State
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From State
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From State
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From State
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'State'
	
--Update the table for Added, Updated and Deleted Counts for Transaction Type
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From TransactionType
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From TransactionType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From TransactionType
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Transaction Type'
	
--Update the table for Added, Updated and Deleted Counts for Underwriter
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Underwriter
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Underwriter
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Underwriter
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Underwriter'				
			
--Update the table for Added, Updated and Deleted Counts for Contract
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From Contract
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From Contract
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From Contract
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Contract'	
				
--Update the table for Added, Updated and Deleted Counts for ContractLayer
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From ContractLayer
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From ContractLayer
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From ContractLayer
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Contract Layer'	
	
--Update the table for Added, Updated and Deleted Counts for Geographic Area
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From GeographicArea
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From GeographicArea
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From GeographicArea
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'Geographic Area'				

--Update the table for Added, Updated and Deleted Counts for Geographic Area
Update @RSCountTable
	Set AddCount = (Select 
				count(*) 
			From ASLOB
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) =@useDate)
	,UpdateCount = (Select 
				count(*) 
			From ASLOB
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 1)
	,DeleteCount = (Select 
				count(*) 
			From ASLOB
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) =@useDate
			And Active = 0)
	Where MappingTable = 'ASLOB'	
	
--Loop  Through the Table and generate a String of HTML
select @Min = min(MapTableID) from @RSCountTable
select @Max = max(MapTableID) from @RSCountTable
    
--Generate HTML Message Header
Set @strHeader = '<HTML style="font-family:verdana;font-size:80%">The below is the status of the EDW Mapping Tables as of <B>' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME + '</B><BR><BR>'
Set @strBody  = @strBody  + '<Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>Mapping Table</b></TD><TD><b>Add Count</b></TD><TD><b>Update Count</b></TD><TD><b>Delete Count</b></TD></TR>'
Set @strTableBody = ''

--Generate HTML Message Body
while @Min <= @Max begin
    Select 
		@strTableBody = 
		Case
			When isNull(AddCount,0) > 0 OR isNull(UpdateCount,0) > 0 OR isNull(DeleteCount,0) > 0 Then
				@strTableBody + '<TR><TD>' 
				+ MappingTable + '</TD><TD Align=Center>' 
				+ Convert(Varchar(10),AddCount) + '</TD><TD Align=Center>' 
				+ Convert(Varchar(10),UpdateCount) + '</TD><TD Align=Center>' 
				+ Convert(Varchar(10),DeleteCount) + '</TD></TR>'
			Else
				@strTableBody
			End
    From @RSCountTable where MapTableID = @Min

    --Increment the Count
    set @Min = @Min + 1
end

If @strTableBody != ''
	Begin
		--Close the HTML Table in the Body
		Set @strBody = @strBody + @strTableBody + '</Table><BR><BR></HTML>'
		Set @strEmailBody = @strHeader + @strBody
	End
Else
	Begin
		--Join Header and Body
		Set @strEmailBody = @strHeader + 'There were no changes to any EDW Code Tables on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME
	End

--Generate HTML Message Subject
Set @strEmailSubject = 'EDW Mapping Table Status as of ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME
