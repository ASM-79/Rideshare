/* eslint-disable @typescript-eslint/no-explicit-any */

export interface Column {
  key: string;
  label: string;
  render?: (row: any) => React.ReactNode;
}

interface DataTableProps {
  columns: Column[];
  data: any[];
  keyField: string;
  emptyMessage?: string;
}

function StatusBadge({ status }: { status: string }) {
  const s = status?.toUpperCase() ?? '';
  let cls = 'bg-gray-700 text-gray-300';

  if (['MATCHED', 'IN_PROGRESS', 'COMPLETED', 'DRIVER_EN_ROUTE'].includes(s))
    cls = 'bg-green-900/60 text-green-400';
  else if (['REQUESTED', 'PENDING'].includes(s))
    cls = 'bg-yellow-900/60 text-yellow-400';
  else if (['CANCELLED', 'CANCELED', 'FAILED'].includes(s))
    cls = 'bg-red-900/60 text-red-400';
  else if (['SCHEDULED', 'ACTIVE'].includes(s))
    cls = 'bg-blue-900/60 text-blue-400';

  return (
    <span
      className={`inline-flex items-center rounded-full px-2.5 py-0.5 text-xs font-semibold uppercase ${cls}`}
    >
      {status}
    </span>
  );
}

export { StatusBadge };

export default function DataTable({
  columns,
  data,
  keyField,
  emptyMessage = 'No records found.',
}: DataTableProps) {
  if (data.length === 0) {
    return (
      <div className="rounded-xl border border-gray-700 bg-gray-800 p-8 text-center text-sm text-gray-500">
        {emptyMessage}
      </div>
    );
  }

  return (
    <div className="overflow-x-auto rounded-xl border border-gray-700">
      <table className="min-w-full divide-y divide-gray-700">
        <thead className="bg-gray-800">
          <tr>
            {columns.map((col) => (
              <th
                key={col.key}
                className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wider text-gray-400"
              >
                {col.label}
              </th>
            ))}
          </tr>
        </thead>
        <tbody className="divide-y divide-gray-700 bg-gray-900">
          {data.map((row) => (
            <tr
              key={String(row[keyField])}
              className="hover:bg-gray-800 transition-colors"
            >
              {columns.map((col) => (
                <td
                  key={col.key}
                  className="whitespace-nowrap px-4 py-3 text-sm text-gray-300"
                >
                  {col.render ? col.render(row) : String(row[col.key] ?? '—')}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
