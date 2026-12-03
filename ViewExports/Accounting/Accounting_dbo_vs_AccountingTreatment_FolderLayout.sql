Create View dbo.vs_AccountingTreatment_FolderLayout
As 

Select distinct cus.SourceSystem as 'SourceSystem', 
							act.SubjectArea as 'SubjectArea',
							act.AccountingTreatmentID, 
							act.Treatment, 
							JournalType, JournalSource
		FROM admin.AccountingTreatment act
		INNER JOIN admin.AccountingTreatmentCustomizations cus
				ON act.AccountingTreatmentID = cus.AccountingTreatmentID
		WHERE cus.Frequency = 2-- @Frequency
	 
