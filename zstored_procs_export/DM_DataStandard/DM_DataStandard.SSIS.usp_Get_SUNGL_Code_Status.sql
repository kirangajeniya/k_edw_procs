-- Database: DM_DataStandard
-- Schema: SSIS
-- Procedure: usp_Get_SUNGL_Code_Status








Create Procedure [SSIS].[usp_Get_SUNGL_Code_Status]
	(
		@StatusDate DateTime,
		@strEmailSubject Varchar(250) OUTPUT,
		@strEmailBody Varchar(8000) OUTPUT
	)
AS
/*
*************************************************************************************************
* Database Name: DM_DataStandard
* Object Name: usp_Get_SUNGL_Codes_Status
* Description: Generates a Email Message in HTML Format to be sent out as alert for SUNGL Code Mapping
* Input Parameters:	
		@StatusDate 
* Output Parameters: @strEmailSubject, @strEmailBody -- Output Parameters

Execution:
	Exec usp_Get_SUNGL_Codes_Status <With Appropriate Parameters>
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 07/15/10	CJ					1.00				Initial Procedure Development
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
Declare @strCountTableBody  Varchar(8000)
Declare @strCountTable Varchar(8000)
Declare @strCodeTable Varchar(8000)
Declare @strCodeTableBody  Varchar(8000)

Set @strCountTable = ''
Set @strCodeTable = ''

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

--Convert the date to mm/dd/yyyy and used in where condition
Set @useDate = convert(Varchar(10),isnull(@StatusDate,'1/1/1900'),101)


--Insert all types of mapping tables into table
Insert Into @RSCountTable(MappingTable) Values('SunGL.ASLOB')
Insert Into @RSCountTable(MappingTable) Values('SunGL.State') 
Insert Into @RSCountTable(MappingTable) Values('SunGL.Branch') 
Insert Into @RSCountTable(MappingTable) Values('SunGL.BusinessType') 
Insert Into @RSCountTable(MappingTable) Values('SunGL.Currency') 
Insert Into @RSCountTable(MappingTable) Values('SunGL.LegalEntity')
Insert Into @RSCountTable(MappingTable) Values('SunGL.LineOfBusiness')
Insert Into @RSCountTable(MappingTable) Values('SunGL.RiskType')


--1. Get ASLOB  Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.ASLOBMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.ASLOBMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.ASLOBMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101) 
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
			Case
				When  convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101) 
				Then '~' + PBM.ASLOBCode + ' - ' + ASLOB.Description
				else ''
			End as [text()] 
			From SUNGL.ASLOBMap PBM
				Inner Join SUNGL.ASLOB ASLOB 
					on ASLOB.CodeValue = PBM.ASLOBCode
			Where O.MappingTable = 'SUNGL.ASLOB'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When  convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) =  convert(varchar(10),@useDate, 101)  
				Then '~' + PBM.ASLOBCode + ' - ' + ASLOB.Description
				else ''
			End as [text()] 
			From SUNGL.ASLOBMap PBM
				Inner Join SUNGL.ASLOB ASLOB 
					on ASLOB.CodeValue = PBM.ASLOBCode
			Where O.MappingTable = 'SUNGL.ASLOB'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
				Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) =  convert(varchar(10),@useDate, 101) and PBM.Active = 0 
				Then '~' + PBM.ASLOBCode + ' - ' + ASLOB.Description
				else ''
				End as [text()] 
			From SUNGL.ASLOBMap PBM
				Inner Join SUNGL.ASLOB ASLOB 
					on ASLOB.CodeValue = PBM.ASLOBCode
			Where O.MappingTable = 'SUNGL.ASLOB'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
				Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) =  convert(varchar(10),@useDate, 101)
				Then '~' + PBM.ASLOBCode + ' - ' + ASLOB.Description
				else ''
				End as [text()] 
		From SUNGL.ASLOBMap PBM
				Inner Join SUNGL.ASLOB ASLOB 
					on ASLOB.CodeValue = PBM.ASLOBCode
			Where O.MappingTable = 'SUNGL.ASLOB'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.ASLOB'

--2. Get State Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.StateMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.StateMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101) 
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.StateMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101) 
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)  
				Then '~' + PBM.StateCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.StateMap PBM
				Inner Join SUNGL.State BR 
					on BR.CodeValue = PBM.StateCode
			Where O.MappingTable = 'SUNGL.State'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)  
				Then '~' + PBM.StateCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.StateMap PBM
				Inner Join SUNGL.State BR 
					on BR.CodeValue = PBM.StateCode
			Where O.MappingTable = 'SUNGL.State'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			--PBM.StateCode + ' - ' + BR.Description  as  [text()] 
				Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) =  convert(varchar(10),@useDate, 101)  and PBM.Active = 0 
				Then '~' + PBM.StateCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.StateMap PBM
				Inner Join SUNGL.State BR 
					on BR.CodeValue = PBM.StateCode
			Where O.MappingTable = 'SUNGL.State'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
		Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)   And PBM.Active = 1 
				Then 	'~' + PBM.StateCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.StateMap PBM
				Inner Join SUNGL.State BR 
					on BR.CodeValue = PBM.StateCode
			Where O.MappingTable = 'SUNGL.State'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.State'

--2A. Get Branch Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.BranchMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.BranchMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.BranchMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  =  convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.BranchCode + ' - ' + BR.Description
				Else ''
			End as [text()] 
			From SUNGL.BranchMap PBM
				Inner Join SUNGL.Branch BR 
					on BR.CodeValue = PBM.BranchCode
			Where O.MappingTable = 'SUNGL.Branch'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.BranchCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BranchMap PBM
				Inner Join SUNGL.Branch BR 
					on BR.CodeValue = PBM.BranchCode
			Where O.MappingTable = 'SUNGL.Branch'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101) And PBM.Active = 0  
					Then '~' + PBM.BranchCode + ' - ' + BR.Description
					else ''
			End as [text()] 
			From SUNGL.BranchMap PBM
				Inner Join SUNGL.Branch BR 
					on BR.CodeValue = PBM.BranchCode
			Where O.MappingTable = 'SUNGL.Branch'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  =  convert(varchar(10),@useDate, 101) And PBM.Active = 1 
				Then '~' + PBM.BranchCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BranchMap PBM
				Inner Join SUNGL.Branch BR 
					on BR.CodeValue = PBM.BranchCode
			Where O.MappingTable = 'SUNGL.Branch'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.Branch'

--3. Get Business Type Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.BusinessTypeMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.BusinessTypeMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.BusinessTypeMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.BusinessTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BusinessTypeMap PBM
				Inner Join Sungl.BusinessType BR 
					on BR.CodeValue = PBM.BusinessTypeCode
			Where O.MappingTable = 'SUNGL.BusinessType'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
		Case
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then 	'~' + PBM.BusinessTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BusinessTypeMap PBM
				Inner Join SUNGL.BusinessType BR 
					on BR.CodeValue = PBM.BusinessTypeCode
			Where O.MappingTable = 'SUNGL.BusinessType'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  =  convert(varchar(10),@useDate, 101)  and BR.active = 0 
				Then '~' + PBM.BusinessTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BusinessTypeMap PBM
				Inner Join SUNGL.BusinessType BR 
					on BR.CodeValue = PBM.BusinessTypeCode
			Where O.MappingTable = 'SUNGL.BusinessType'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  =  convert(varchar(10),@useDate, 101) And PBM.Active = 1 
				Then '~' + PBM.BusinessTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.BusinessTypeMap PBM
				Inner Join SUNGL.BusinessType BR 
					on BR.CodeValue = PBM.BusinessTypeCode
			Where O.MappingTable = 'SUNGL.BusinessType'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.BusinessType'

--4. Get Currency Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.Currency
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.Currency
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.Currency
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.CurrencyCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.CurrencyMap PBM
				Inner Join SUNGL.Currency BR 
					on BR.CodeValue = PBM.CurrencyCode
			Where O.MappingTable = 'SUNGL.Currency'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When  convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.CurrencyCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.CurrencyMap PBM
				Inner Join SUNGL.Currency BR 
					on BR.CodeValue = PBM.CurrencyCode
			Where O.MappingTable = 'SUNGL.Currency'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)   And PBM.Active = 0 
				Then '~' + PBM.CurrencyCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.CurrencyMap PBM
				Inner Join SUNGL.Currency BR 
					on BR.CodeValue = PBM.CurrencyCode
			Where O.MappingTable = 'SUNGL.Currency'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101) And PBM.Active = 1 
				then '~' + PBM.CurrencyCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.CurrencyMap PBM
				Inner Join SUNGL.Currency BR 
					on BR.CodeValue = PBM.CurrencyCode
			Where O.MappingTable = 'SUNGL.Currency'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.Currency'

--5. Get LegalEntity Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.LegalEntityMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  )
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.LegalEntityMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.LegalEntityMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			 Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.LegalEntityCode + ' - ' + BR.Description
			End as [text()] 
			From SUNGL.LegalEntityMap PBM
				Inner Join SUNGL.LegalEntity BR 
					on BR.CodeValue = PBM.LegalEntityCode
			Where O.MappingTable = 'SUNGL.LegalEntity'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.LegalEntityCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LegalEntityMap PBM
				Inner Join SUNGL.LegalEntity BR 
					on BR.CodeValue = PBM.LegalEntityCode
			Where O.MappingTable = 'SUNGL.LegalEntity'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  And PBM.Active = 0 
				Then '~' + PBM.LegalEntityCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LegalEntityMap PBM
				Inner Join SUNGL.LegalEntity BR 
					on BR.CodeValue = PBM.EDWLegalEntityCode
			Where O.MappingTable = 'SUNGL.LegalEntity'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  =  convert(varchar(10),@useDate, 101) And PBM.Active = 1 
				Then '~' + PBM.LegalEntityCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LegalEntityMap PBM
				Inner Join SUNGL.LegalEntity BR 
					on BR.CodeValue = PBM.LegalEntityCode
			Where O.MappingTable = 'SUNGL.LegalEntity'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.LegalEntity'

--6. Get LineOfBusiness Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.LineOfBusinessMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101))
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.LineOfBusinessMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.LineOfBusinessMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.LineOfBusinessCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LineOfBusinessMap PBM
				Inner Join SUNGL.LineOfBusiness BR 
					on BR.CodeValue = PBM.LineofBusinessCode			
			Where O.MappingTable = 'SUNGL.LineofBusiness'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When  convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = 	convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.LineofBusinessCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LineofBusinessMap PBM
				Inner Join SUNGL.LineofBusiness BR 
					on BR.CodeValue = PBM.LineofBusinessCode
			Where O.MappingTable = 'SUNGL.LineofBusiness'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)  And PBM.Active = 0 
				Then '~' + PBM.LineofBusinessCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.LineofBusinessMap PBM
				Inner Join SUNGL.LineofBusiness BR 
					on BR.CodeValue = PBM.LineofBusinessCode
			Where O.MappingTable = 'SUNGL.LineofBusiness'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101) 	And PBM.Active = 1 
						Then '~' + PBM.LineofBusinessCode + ' - ' + BR.Description
				else ''		
			End as [text()] 
			From SUNGL.LineofBusinessMap PBM
				Inner Join SUNGL.LineofBusiness BR 
					on BR.CodeValue = PBM.LineofBusinessCode
			Where O.MappingTable = 'SUNGL.LineofBusiness'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.LineofBusiness'

--7. Get RiskType Statistics
Update @RSCountTable	
Set 
	NewCodes_Today = SubQ.NewCodes_Today
	,NewCodes_Pending = SubQ.NewCodes_Pending
	,Today_DeActivated =SubQ.Today_DeActivated
	,Today_Activated = SubQ.Today_Activated
	,AddCount = (Select 
				count(*) 
			From SUNGL.RiskTypeMap
			Where convert(Varchar(10),isnull(EntryDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  )
	,UpdateCount = (Select 
				count(*) 
			From SUNGL.RiskTypeMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
			And Active = 1)
	,DeleteCount = (Select 
				count(*)
			From SUNGL.RiskTypeMap
			Where convert(Varchar(10),isnull(UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  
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
			Case
				When convert(Varchar(10),isnull(PBM.EntryDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.RiskTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.RiskTypeMap PBM
				Inner Join SUNGL.RiskType BR 
					on BR.CodeValue = PBM.RiskTypeCode
			Where O.MappingTable = 'SUNGL.RiskType'
			for xml path('')
		) D(alist)
		CROSS APPLY
		(Select
			Case
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101)   
				Then '~' + PBM.RiskTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.RiskTypeMap PBM
				Inner Join SUNGL.RiskType BR 
					on BR.CodeValue = PBM.RiskTypeCode
			Where O.MappingTable = 'SUNGL.RiskType'
			for xml path('')
		) D1(alist)
		CROSS APPLY
		(Select
			Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101)  = convert(varchar(10),@useDate, 101) And PBM.Active = 0 
				Then '~' + PBM.RiskTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.RiskTypeMap PBM
				Inner Join SUNGL.RiskType BR 
					on BR.CodeValue = PBM.RiskTypeCode
			Where O.MappingTable = 'SUNGL.RiskType'
			for xml path('')
		) D2(alist)
		CROSS APPLY
		(Select
		Case	
				When convert(Varchar(10),isnull(PBM.UpdateDate,'1/1/1900'),101) = convert(varchar(10),@useDate, 101)  And PBM.Active = 1 
				Then 	'~' + PBM.RiskTypeCode + ' - ' + BR.Description
				else ''
			End as [text()] 
			From SUNGL.RiskTypeMap PBM
				Inner Join SUNGL.RiskType BR 
					on BR.CodeValue = PBM.RiskTypeCode
			Where O.MappingTable = 'SUNGL.RiskType'
			for xml path('')
		) D3(alist)			
) SubQ			
on RCT.MappingTable = SubQ.MappingTable		
Where RCT.MappingTable ='SUNGL.RiskType'



-------------------------------------------------------------

--Loop  Through the Table and generate a String of HTML
select @Min = min(MapTableID) from @RSCountTable
select @Max = max(MapTableID) from @RSCountTable
    
--Generate HTML Message Header
Set @strHeader = '<HTML style="font-family:verdana;font-size:80%">The below is the status of the SUNGL Mapping Tables as of <B>' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME + '</B><BR><BR>'
Set @strCountTable  = '<Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>Mapping Table</b></TD><TD><b>Add Count</b></TD><TD><b>Update Count</b></TD><TD><b>Delete Count</b></TD></TR>'
Set @strCodeTable   = 'The Below is the Status of SUNGL Codes as of <B>' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + '</B><Br><BR><Table style="font-family:verdana;font-size:100%" border="1" CellPadding=3 CellSpacing=0><TR><TD><b>Mapping Table</b></TD><TD><b>Todays New Codes</b></TD><TD><b>Pending New Codes</b></TD><TD><b>DeActivated Codes</b></TD><TD><b>Activated Codes</b></TD></TR>'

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
			When Len(NewCodes_Today) > 0 OR Len(NewCodes_Pending) > 0 OR Len(Today_DeActivated) > 0 OR Len(Today_Activated) > 0 Then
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
		Set @strCountTable = 'There were no updates to any Code Tables on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME + '<BR><BR>'
	End


If @strCodeTableBody != ''
	Begin
		--Close the HTML Table in the Body
		Set @strCodeTable = @strCodeTable  + Replace(@strCodeTableBody,'~','<BR>')  + '</Table><BR><BR>'
		Set @strCodeTable = @strCodeTable  + '<b>Notes:</b><BR><BR><b>1. Todays New Codes:</b> New Codes added in EDW and need Appropriate SUNGL Codes.<Br>'
		Set @strCodeTable = @strCodeTable  + '<b>2. Pending New Codes:</b> Codes added in EDW earlier and have not been mapped to SUNGL Code Yet.<Br>'
		Set @strCodeTable = @strCodeTable  + '<b>3. DeActivated Codes:</b> Codes no longer in EDW and have been set Active = 0 in SUNGL Mapping.<Br>'
		Set @strCodeTable = @strCodeTable  + '<b>4. Activated Codes:</b> Codes in EDW which were earlier UnActive have now been made active and and have been set Active = 1 in SUNGL Mapping.<Br>'
	End
Else
	Begin
		--Join Header and Body
		Set @strCodeTable  = 'There were no changes to any Code Tables on ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME
	End
	
--Generate HTML Message Subject
Set @strEmailSubject = 'SUNGL Mapping Table Status as of ' + Replace(convert(Varchar(11),isnull(@useDate,'1/1/1900'),106),' ','-') + ' : ' + @@SERVERNAME
Set @strEmailBody = @strHeader + @strCountTable + '<BR>' + @strCodeTable + '</HTML>'





