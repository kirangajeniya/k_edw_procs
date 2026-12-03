
CREATE VIEW premium_labuan.VW_Statistics
AS
    SELECT  A.styp AS StatTypeCode ,
            A.stypel AS [StatCodeLongDesc] ,
            A.stypes AS [StatCodeShortDesc] ,
            B.sval AS [StatValueCode] ,
            B.svald AS [StatValueShortDesc] ,
            B.slimit AS [ValueLimit] ,
            B.svalld AS [StatValueLongDesc] ,
            B.colno
    FROM    premium_labuan.xmm047 A
            JOIN premium_labuan.xmm048 B ON A.styp = B.styp;

