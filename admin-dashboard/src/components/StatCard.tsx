interface StatCardProps {
  label: string;
  value: number | string;
  color?: 'green' | 'yellow' | 'blue' | 'purple' | 'gray';
}

const colorMap = {
  green: 'bg-green-900/40 border-green-700 text-green-400',
  yellow: 'bg-yellow-900/40 border-yellow-700 text-yellow-400',
  blue: 'bg-blue-900/40 border-blue-700 text-blue-400',
  purple: 'bg-purple-900/40 border-purple-700 text-purple-400',
  gray: 'bg-gray-800 border-gray-700 text-gray-300',
};

export default function StatCard({ label, value, color = 'gray' }: StatCardProps) {
  return (
    <div className={`rounded-xl border p-6 ${colorMap[color]}`}>
      <p className="text-sm font-medium text-gray-400">{label}</p>
      <p className={`mt-2 text-4xl font-bold ${colorMap[color].split(' ')[2]}`}>{value}</p>
    </div>
  );
}
