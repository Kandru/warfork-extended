// Shared pagination policy: commands opt in to one CVar and slice rows with
// these helpers instead of each owning page-size limits.

const int WE_PAGINATION_MAX_PAGE_SIZE = 50;

int WE_PaginationPageSize()
{
    int size = we_pagination_page_size.integer;
    if ( size < 1 )
        size = 1;
    if ( size > WE_PAGINATION_MAX_PAGE_SIZE )
        size = WE_PAGINATION_MAX_PAGE_SIZE;
    return size;
}

int WE_PaginationPageCount( int total )
{
    if ( total <= 0 )
        return 0;
    int size = WE_PaginationPageSize();
    return ( total + size - 1 ) / size;
}

bool WE_PaginationRange( int total, int page, int &out start, int &out end )
{
    start = 0;
    end = 0;
    if ( total <= 0 || page < 1 )
        return false;
    int size = WE_PaginationPageSize();
    int pages = ( total + size - 1 ) / size;
    if ( page > pages )
        return false;
    start = ( page - 1 ) * size;
    end = start + size;
    if ( end > total )
        end = total;
    return true;
}
