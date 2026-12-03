
CREATE VIEW dbo.day
AS
    /**********************************************************************************
	**		Name:	dbo.today_info
	**		Desc:	A view to be used by cognos for reporting purposes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/13/2012		Neil Reilly		Displays accounting period info and etl.dbo.day info for today's date
	**
	**		
	**********************************************************************************/
SELECT * FROM etl.dbo.day



